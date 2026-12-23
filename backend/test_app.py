import pytest
from fastapi.testclient import TestClient

import app

client = TestClient(app.app)


def test_leagues():
    response = client.get('/api/leagues')
    assert response.status_code == 200
    assert len(response.json()['response']) == 5


@pytest.mark.asyncio
async def test_team_squad_maps_complete_player_array(monkeypatch, tmp_path):
    app.CACHE_DB = tmp_path / 'cache.sqlite3'
    app.API_KEY = 'test-key'
    app.init_db()

    async def fake_api_get(path, params):
        assert path == 'players/squads'
        return {'response': [{'team': {'id': 40}, 'players': [
            {'id': 1, 'name': 'Player One', 'age': 24, 'number': 1, 'position': 'Goalkeeper', 'photo': 'https://example.com/1.png'},
            {'id': 2, 'name': 'Player Two', 'age': 27, 'number': 8, 'position': 'Midfielder', 'photo': None},
        ]}]}

    monkeypatch.setattr(app, 'api_get', fake_api_get)
    response = await app.team_squad(40, refresh=True)
    assert len(response['response']) == 2
    assert response['response'][0]['name'] == 'Player One'
    assert response['response'][1]['photo'].endswith('/2.png')
