import os
import sqlite3
import time
from pathlib import Path
from typing import Any

import httpx
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

BASE_DIR = Path(__file__).resolve().parent
CACHE_DB = BASE_DIR / "football_cache.sqlite3"
API_BASE_URL = os.getenv("API_FOOTBALL_BASE_URL", "https://v3.football.api-sports.io/").rstrip("/")
API_KEY = os.getenv("API_FOOTBALL_KEY", "")

LEAGUES = [
    {"id": 39, "name": "Premier League", "country": "England"},
    {"id": 140, "name": "La Liga", "country": "Spain"},
    {"id": 135, "name": "Serie A", "country": "Italy"},
    {"id": 78, "name": "Bundesliga", "country": "Germany"},
    {"id": 61, "name": "Ligue 1", "country": "France"},
]

app = FastAPI(title="FOOTBALL LEGENDS API Proxy")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["GET", "OPTIONS"], allow_headers=["*"])


def init_db() -> None:
    with sqlite3.connect(CACHE_DB) as conn:
        conn.execute("CREATE TABLE IF NOT EXISTS cache (key TEXT PRIMARY KEY, payload TEXT NOT NULL, expires_at REAL NOT NULL)")
        conn.execute("CREATE TABLE IF NOT EXISTS sync_meta (key TEXT PRIMARY KEY, updated_at REAL NOT NULL)")


def get_cache(key: str) -> dict[str, Any] | None:
    with sqlite3.connect(CACHE_DB) as conn:
        row = conn.execute("SELECT payload, expires_at FROM cache WHERE key = ?", (key,)).fetchone()
    if not row:
        return None
    import json
    if row[1] < time.time():
        return None
    return json.loads(row[0])


def get_stale_cache(key: str) -> dict[str, Any] | None:
    with sqlite3.connect(CACHE_DB) as conn:
        row = conn.execute("SELECT payload FROM cache WHERE key = ?", (key,)).fetchone()
    if not row:
        return None
    import json
    return json.loads(row[0])


def set_cache(key: str, payload: dict[str, Any], ttl_seconds: int) -> None:
    import json
    with sqlite3.connect(CACHE_DB) as conn:
        conn.execute("INSERT INTO cache(key, payload, expires_at) VALUES(?, ?, ?) ON CONFLICT(key) DO UPDATE SET payload=excluded.payload, expires_at=excluded.expires_at", (key, json.dumps(payload), time.time() + ttl_seconds))
        conn.execute("INSERT INTO sync_meta(key, updated_at) VALUES(?, ?) ON CONFLICT(key) DO UPDATE SET updated_at=excluded.updated_at", (key, time.time()))


def last_sync(key: str) -> float | None:
    with sqlite3.connect(CACHE_DB) as conn:
        row = conn.execute("SELECT updated_at FROM sync_meta WHERE key = ?", (key,)).fetchone()
    return row[0] if row else None


async def api_get(path: str, params: dict[str, Any]) -> dict[str, Any]:
    if not API_KEY:
        raise HTTPException(status_code=503, detail="API_FOOTBALL_KEY is not configured")
    headers = {"x-apisports-key": API_KEY, "Accept": "application/json"}
    async with httpx.AsyncClient(timeout=20.0) as client:
        response = await client.get(f"{API_BASE_URL}/{path.lstrip('/')}", headers=headers, params=params)
    if response.status_code == 429:
        raise HTTPException(status_code=429, detail="API-Football rate limit reached")
    if response.status_code >= 400:
        raise HTTPException(status_code=response.status_code, detail="API-Football request failed")
    return response.json()


@app.on_event("startup")
def startup() -> None:
    init_db()


@app.get("/api/leagues")
def leagues() -> dict[str, Any]:
    return {"response": LEAGUES, "cached": False, "lastSync": None}


@app.get("/api/leagues/{league_id}/teams")
async def league_teams(league_id: int, season: int = Query(2026), refresh: bool = False) -> dict[str, Any]:
    key = f"league:{league_id}:season:{season}:teams"
    if not refresh:
        cached = get_cache(key)
        if cached:
            return cached
    try:
        data = await api_get("teams", {"league": league_id, "season": season})
        teams: list[dict[str, Any]] = []
        for row in data.get("response", []):
            team = row.get("team") or {}
            venue = row.get("venue") or {}
            team_id = team.get("id")
            if team_id is None:
                continue
            teams.append({
                "id": team_id,
                "name": team.get("name") or "Unknown club",
                "code": team.get("code"),
                "country": team.get("country"),
                "logo": team.get("logo") or f"https://media.api-sports.io/football/teams/{team_id}.png",
                "founded": team.get("founded"),
                "national": team.get("national", False),
                "venue": venue,
            })
        result = {"leagueId": league_id, "season": season, "response": teams, "cached": False, "lastSync": time.time()}
        set_cache(key, result, 24 * 60 * 60)
        return result
    except HTTPException as error:
        stale = get_stale_cache(key)
        if stale:
            stale = dict(stale)
            stale["cached"] = True
            stale["lastSync"] = last_sync(key)
            stale["warning"] = str(error.detail)
            return stale
        raise


@app.get("/api/teams/{team_id}/squad")
async def team_squad(team_id: int, refresh: bool = False) -> dict[str, Any]:
    key = f"team:{team_id}:squad"
    if not refresh:
        cached = get_cache(key)
        if cached:
            return cached
    try:
        data = await api_get("players/squads", {"team": team_id})
        players: list[dict[str, Any]] = []
        for row in data.get("response", []):
            for player in row.get("players", []):
                player_id = player.get("id")
                if player_id is None:
                    continue
                players.append({
                    "id": player_id,
                    "name": player.get("name") or "Unknown player",
                    "age": player.get("age"),
                    "number": player.get("number"),
                    "position": player.get("position") or "Unknown",
                    "photo": player.get("photo") or f"https://media.api-sports.io/football/players/{player_id}.png",
                })
        unique: dict[int, dict[str, Any]] = {player["id"]: player for player in players}
        result = {"teamId": team_id, "response": list(unique.values()), "cached": False, "lastSync": time.time()}
        set_cache(key, result, 12 * 60 * 60)
        return result
    except HTTPException as error:
        stale = get_stale_cache(key)
        if stale:
            stale = dict(stale)
            stale["cached"] = True
            stale["lastSync"] = last_sync(key)
            stale["warning"] = str(error.detail)
            return stale
        raise


@app.get("/api/players/{player_id}")
async def player_details(player_id: int, season: int = Query(2026), refresh: bool = False) -> dict[str, Any]:
    key = f"player:{player_id}:season:{season}"
    if not refresh:
        cached = get_cache(key)
        if cached:
            return cached
    try:
        data = await api_get("players", {"id": player_id, "season": season})
        result = {"id": player_id, "response": data.get("response", []), "cached": False, "lastSync": time.time()}
        set_cache(key, result, 24 * 60 * 60)
        return result
    except HTTPException as error:
        stale = get_stale_cache(key)
        if stale:
            stale = dict(stale)
            stale["cached"] = True
            stale["lastSync"] = last_sync(key)
            stale["warning"] = str(error.detail)
            return stale
        raise
