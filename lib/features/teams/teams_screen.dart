import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/networking/football_api_client.dart';
import '../../core/theme/app_theme.dart';

class ApiClub {
  final int id;
  final String name;
  final String logo;
  final String country;
  const ApiClub({
    required this.id,
    required this.name,
    required this.logo,
    required this.country,
  });

  factory ApiClub.fromJson(Map<String, dynamic> json) => ApiClub(
    id: json['id'] as int,
    name: json['name'] as String,
    logo: json['logo'] as String,
    country: json['country'] as String? ?? '',
  );
}

class ApiPlayer {
  final int id;
  final String name;
  final int? age;
  final int? number;
  final String position;
  final String photo;
  const ApiPlayer({
    required this.id,
    required this.name,
    this.age,
    this.number,
    required this.position,
    required this.photo,
  });

  factory ApiPlayer.fromJson(Map<String, dynamic> json) => ApiPlayer(
    id: json['id'] as int,
    name: json['name'] as String? ?? 'Unknown player',
    age: json['age'] as int?,
    number: json['number'] as int?,
    position: json['position'] as String? ?? 'Unknown',
    photo: json['photo'] as String? ?? '',
  );
}

class TeamsScreen extends StatefulWidget {
  const TeamsScreen({super.key});
  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  final _client = FootballApiClient();
  int season = 2026;
  late Future<_TeamsLoad> _load;

  static const _leagues = <Map<String, Object>>[
    {'id': 39, 'name': 'Premier League'},
    {'id': 140, 'name': 'La Liga'},
    {'id': 135, 'name': 'Serie A'},
    {'id': 78, 'name': 'Bundesliga'},
    {'id': 61, 'name': 'Ligue 1'},
  ];

  @override
  void initState() {
    super.initState();
    _load = _loadTeams(false);
  }

  Future<_TeamsLoad> _loadTeams(bool refresh) async {
    final sections = <String, List<ApiClub>>{};
    String? warning;
    double? lastSync;
    for (final league in _leagues) {
      try {
        final data = await _client.getConfigurableData(
          '/api/leagues/${league['id']}/teams?season=$season&refresh=$refresh',
        );
        final list = (data['response'] as List<dynamic>? ?? const [])
            .map(
              (item) =>
                  ApiClub.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList();
        final unique = <int, ApiClub>{for (final club in list) club.id: club};
        sections[league['name'] as String] = unique.values.toList();
        if (data['cached'] == true) {
          warning = data['warning'] as String? ?? warning;
        }
        lastSync = (data['lastSync'] as num?)?.toDouble() ?? lastSync;
      } on FootballApiException catch (error) {
        warning = '${warning ?? ''}\n${error.message}'.trim();
        sections[league['name'] as String] = const [];
      } catch (_) {
        warning = '${warning ?? ''}\nBackend unavailable'.trim();
        sections[league['name'] as String] = const [];
      }
    }
    return _TeamsLoad(sections: sections, warning: warning, lastSync: lastSync);
  }

  void _refresh() {
    final load = _loadTeams(true);
    setState(() {
      _load = load;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      appBar: AppBar(
        title: const Text(
          'TEAMS',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          PopupMenuButton<int>(
            onSelected: (value) {
              final load = _loadTeams(false);
              setState(() {
                season = value;
                _load = load;
              });
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 2025, child: Text('2025/2026')),
              PopupMenuItem(value: 2026, child: Text('2026/2027')),
            ],
          ),
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_TeamsLoad>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _errorState('Unable to load clubs');
          }
          final result = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (result.warning != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    result.warning!,
                    style: const TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                ),
              if (result.lastSync != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Last successful sync: ${DateTime.fromMillisecondsSinceEpoch((result.lastSync! * 1000).round()).toLocal()}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ),
              for (final league in _leagues)
                _LeagueSection(
                  name: league['name'] as String,
                  clubs: result.sections[league['name']] ?? const [],
                  season: season,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _errorState(String message) => Center(
    child: Text(message, style: const TextStyle(color: Colors.white54)),
  );
}

class _TeamsLoad {
  final Map<String, List<ApiClub>> sections;
  final String? warning;
  final double? lastSync;
  const _TeamsLoad({required this.sections, this.warning, this.lastSync});
}

class _LeagueSection extends StatelessWidget {
  final String name;
  final List<ApiClub> clubs;
  final int season;
  const _LeagueSection({
    required this.name,
    required this.clubs,
    required this.season,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 600
            ? 2
            : constraints.maxWidth < 900
            ? 3
            : constraints.maxWidth < 1400
            ? 4
            : 6;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (clubs.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Text(
                  'No cached clubs available.',
                  style: TextStyle(color: Colors.white38),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: clubs.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (_, i) =>
                    _ClubCard(club: clubs[i], leagueName: name, season: season),
              ),
            const SizedBox(height: 18),
          ],
        );
      },
    );
  }
}

class _ClubCard extends StatelessWidget {
  final ApiClub club;
  final String leagueName;
  final int season;
  const _ClubCard({
    required this.club,
    required this.leagueName,
    required this.season,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.panel,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ClubSquadScreen(
              club: club,
              leagueName: leagueName,
              season: season,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: CachedNetworkImage(
                  imageUrl: club.logo,
                  fit: BoxFit.contain,
                  errorWidget: (_, _, _) => const Icon(
                    Icons.shield_outlined,
                    size: 58,
                    color: Colors.white38,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                club.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ClubSquadScreen extends StatefulWidget {
  final ApiClub club;
  final String leagueName;
  final int season;
  const ClubSquadScreen({
    super.key,
    required this.club,
    required this.leagueName,
    required this.season,
  });
  @override
  State<ClubSquadScreen> createState() => _ClubSquadScreenState();
}

class _ClubSquadScreenState extends State<ClubSquadScreen> {
  final _client = FootballApiClient();
  late Future<_SquadLoad> _load;

  @override
  void initState() {
    super.initState();
    _load = _fetch(false);
  }

  Future<_SquadLoad> _fetch(bool refresh) async {
    final data = await _client.getConfigurableData(
      '/api/teams/${widget.club.id}/squad?refresh=$refresh',
    );
    final players = (data['response'] as List<dynamic>? ?? const [])
        .map(
          (item) => ApiPlayer.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    final unique = <int, ApiPlayer>{
      for (final player in players) player.id: player,
    };
    return _SquadLoad(
      players: unique.values.toList(),
      cached: data['cached'] == true,
      lastSync: (data['lastSync'] as num?)?.toDouble(),
      warning: data['warning'] as String?,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      appBar: AppBar(
        title: Text(widget.club.name),
        actions: [
          IconButton(
            onPressed: () {
              final load = _fetch(true);
              setState(() {
                _load = load;
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_SquadLoad>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Squad unavailable: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54),
              ),
            );
          }
          if (!snapshot.hasData) return const SizedBox.shrink();
          final squad = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.club.logo,
                    height: 96,
                    fit: BoxFit.contain,
                    errorWidget: (_, _, _) =>
                        const Icon(Icons.shield_outlined, size: 72),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.club.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          widget.leagueName,
                          style: const TextStyle(color: Colors.white54),
                        ),
                        Text(
                          '${squad.players.length} available squad players',
                          style: const TextStyle(color: AppTheme.green),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (squad.lastSync != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Last successful sync: ${DateTime.fromMillisecondsSinceEpoch((squad.lastSync! * 1000).round()).toLocal()} · ${squad.cached ? 'cached' : 'live'}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ),
              if (squad.warning != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    squad.warning!,
                    style: const TextStyle(color: Colors.amber, fontSize: 12),
                  ),
                ),
              for (final section in _squadSections(squad.players))
                if (section.players.isNotEmpty)
                  _PlayerSection(
                    title: section.title,
                    players: section.players,
                    season: widget.season,
                  ),
            ],
          );
        },
      ),
    );
  }

  List<_SquadSection> _squadSections(List<ApiPlayer> players) {
    bool match(ApiPlayer p, List<String> values) =>
        values.any((value) => p.position.toLowerCase().contains(value));
    return [
      _SquadSection(
        'Goalkeepers',
        players.where((p) => match(p, ['goalkeeper', 'keeper'])).toList(),
      ),
      _SquadSection(
        'Defenders',
        players
            .where((p) => match(p, ['defender', 'defence', 'back']))
            .toList(),
      ),
      _SquadSection(
        'Midfielders',
        players.where((p) => match(p, ['midfielder', 'midfield'])).toList(),
      ),
      _SquadSection(
        'Attackers',
        players
            .where(
              (p) => !match(p, [
                'goalkeeper',
                'keeper',
                'defender',
                'defence',
                'back',
                'midfielder',
                'midfield',
              ]),
            )
            .toList(),
      ),
    ];
  }
}

class _SquadLoad {
  final List<ApiPlayer> players;
  final bool cached;
  final double? lastSync;
  final String? warning;
  const _SquadLoad({
    required this.players,
    required this.cached,
    this.lastSync,
    this.warning,
  });
}

class _SquadSection {
  final String title;
  final List<ApiPlayer> players;
  const _SquadSection(this.title, this.players);
}

class _PlayerSection extends StatelessWidget {
  final String title;
  final List<ApiPlayer> players;
  final int season;
  const _PlayerSection({
    required this.title,
    required this.players,
    required this.season,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 18),
      Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth < 600
              ? 2
              : constraints.maxWidth < 900
              ? 3
              : constraints.maxWidth < 1400
              ? 4
              : 6;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: players.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (_, i) =>
                _PlayerCard(player: players[i], season: season),
          );
        },
      ),
    ],
  );
}

class _PlayerCard extends StatelessWidget {
  final ApiPlayer player;
  final int season;
  const _PlayerCard({required this.player, required this.season});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.panel,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PlayerDetailsScreen(player: player, season: season),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CachedNetworkImage(
                imageUrl: player.photo,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, _) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (_, _, _) => const Center(
                  child: Icon(
                    Icons.person_outline,
                    size: 54,
                    color: Colors.white38,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '#${player.number ?? '—'} · ${player.position}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayerDetailsScreen extends StatefulWidget {
  final ApiPlayer player;
  final int season;
  const PlayerDetailsScreen({
    super.key,
    required this.player,
    required this.season,
  });
  @override
  State<PlayerDetailsScreen> createState() => _PlayerDetailsScreenState();
}

class _PlayerDetailsScreenState extends State<PlayerDetailsScreen> {
  late final Future<Map<String, dynamic>> _details;
  @override
  void initState() {
    super.initState();
    _details = FootballApiClient().getConfigurableData(
      '/api/players/${widget.player.id}?season=${widget.season}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      appBar: AppBar(title: Text(widget.player.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: CachedNetworkImage(
                    imageUrl: widget.player.photo,
                    height: 380,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const SizedBox(
                      height: 380,
                      child: Center(
                        child: Icon(
                          Icons.person_outline,
                          size: 80,
                          color: Colors.white38,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.player.name,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '#${widget.player.number ?? '—'} · ${widget.player.position}${widget.player.age == null ? '' : ' · ${widget.player.age} years'}',
                  style: const TextStyle(color: AppTheme.green),
                ),
                const SizedBox(height: 16),
                FutureBuilder<Map<String, dynamic>>(
                  future: _details,
                  builder: (_, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return const Text(
                        'Additional player data is unavailable.',
                        style: TextStyle(color: Colors.white54),
                      );
                    }
                    final rows =
                        snapshot.data?['response'] as List<dynamic>? ??
                        const [];
                    if (rows.isEmpty) {
                      return const Text(
                        'No additional player statistics available.',
                        style: TextStyle(color: Colors.white54),
                      );
                    }
                    final row = Map<String, dynamic>.from(rows.first as Map);
                    final nationality = row['player'] is Map
                        ? Map<String, dynamic>.from(
                            row['player'] as Map,
                          )['nationality']
                        : null;
                    return Text(
                      nationality == null
                          ? 'Position: ${widget.player.position}'
                          : 'Nationality: $nationality',
                      style: const TextStyle(color: Colors.white54),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
