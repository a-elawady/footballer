import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'core/storage/app_preferences.dart';
import 'features/tactics/tactical_pitch.dart';
import 'features/legends/football_data.dart';
import 'features/legends/legend_models.dart';
import 'core/widgets/fixed_football_pitch.dart';
import 'features/teams/teams_screen.dart';
import 'features/legends/legends_screen.dart';
import 'features/home/lineup_manager_screen.dart';

void main() => runApp(const ProviderScope(child: FootballLegendsApp()));

class FootballLegendsApp extends StatelessWidget {
  const FootballLegendsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FOOTBALL LEGENDS',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark(),
    locale: null,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const AppShell(),
  );
}

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) => const LineupManagerScreen();
}

class Header extends StatelessWidget {
  final String title, subtitle;
  const Header({super.key, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.white38,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
      const Row(
        children: [
          Icon(Icons.sync, size: 16, color: Colors.white38),
          SizedBox(width: 6),
          Text(
            'Curated data',
            style: TextStyle(fontSize: 12, color: Colors.white38),
          ),
        ],
      ),
    ],
  );
}

class HomeView extends StatelessWidget {
  const HomeView({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                children: [
                  const Text(
                    'FOOTBALL LEGENDS',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const FixedFootballPitch(),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _NavigationButton(
                          label: 'TEAMS',
                          icon: Icons.sports_soccer,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TeamsScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _NavigationButton(
                          label: 'LEGENDS',
                          icon: Icons.emoji_events_outlined,
                          gold: true,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LegendsScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool gold;
  const _NavigationButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.gold = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = gold ? const Color(0xFFD7B46A) : AppTheme.green;
    return Material(
      color: AppTheme.panel,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 96,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayerCard extends StatelessWidget {
  final PlayerProfile player;
  const PlayerCard({super.key, required this.player});
  @override
  Widget build(BuildContext context) => Container(
    width: 160,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppTheme.panel,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Center(
            child: Container(
              width: 90,
              height: 120,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: const Color(0xFF263128),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                player.number.toString(),
                style: const TextStyle(
                  fontSize: 48,
                  color: AppTheme.green,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
        Text(
          player.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        Text(
          '${player.club} · ${player.position}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: Colors.white54),
        ),
      ],
    ),
  );
}

class TacticsView extends StatefulWidget {
  const TacticsView({super.key});
  @override
  State<TacticsView> createState() => _TacticsViewState();
}

class _TacticsViewState extends State<TacticsView> {
  String formation = '4-3-3';
  String mentality = 'Balanced';
  double press = 65;
  double width = 55;
  bool saved = false;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1000;
    final controls = _TacticalControls(
      formation: formation,
      mentality: mentality,
      press: press,
      width: width,
      onFormation: (v) => setState(() => formation = v),
      onMentality: (v) => setState(() => mentality = v),
      onPress: (v) => setState(() => press = v),
      onWidth: (v) => setState(() => width = v),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Header(
            title: 'TACTICAL BOARD',
            subtitle: 'MATCH PLAN / FIRST XI',
          ),
          const SizedBox(height: 18),
          compact
              ? Column(
                  children: [
                    AspectRatio(
                      aspectRatio: .72,
                      child: TacticalPitch(
                        players: FootballData.players.take(11).toList(),
                        formation: formation,
                      ),
                    ),
                    const SizedBox(height: 16),
                    controls,
                  ],
                )
              : SizedBox(
                  height: 650,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: TacticalPitch(
                          players: FootballData.players.take(11).toList(),
                          formation: formation,
                        ),
                      ),
                      const SizedBox(width: 18),
                      SizedBox(width: 300, child: controls),
                    ],
                  ),
                ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () async {
                setState(() => saved = true);
                final prefs = AppPreferences();
                await prefs.setString('formation', formation);
                await prefs.setString('mentality', mentality);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tactical plan saved locally')),
                );
              },
              icon: Icon(saved ? Icons.check : Icons.save),
              label: Text(saved ? 'Saved' : 'Save formation'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TacticalControls extends StatelessWidget {
  final String formation, mentality;
  final double press, width;
  final ValueChanged<String> onFormation, onMentality;
  final ValueChanged<double> onPress, onWidth;
  const _TacticalControls({
    required this.formation,
    required this.mentality,
    required this.press,
    required this.width,
    required this.onFormation,
    required this.onMentality,
    required this.onPress,
    required this.onWidth,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppTheme.panel,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'FORMATION',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: formation,
          items: const [
            '4-3-3',
            '4-2-3-1',
            '3-5-2',
            '4-4-2',
            '3-4-3',
          ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) => v == null ? null : onFormation(v),
        ),
        const SizedBox(height: 18),
        const Text(
          'MENTALITY',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'Defensive', label: Text('DEF')),
            ButtonSegment(value: 'Balanced', label: Text('BAL')),
            ButtonSegment(value: 'Attacking', label: Text('ATT')),
          ],
          selected: {mentality},
          onSelectionChanged: (v) => onMentality(v.first),
        ),
        const SizedBox(height: 22),
        _slider('PRESSING INTENSITY', press, onPress),
        _slider('PITCH WIDTH', width, onWidth),
      ],
    ),
  );

  Widget _slider(String label, double value, ValueChanged<double> onChanged) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
              Text(
                '${value.round()}%',
                style: const TextStyle(color: AppTheme.green),
              ),
            ],
          ),
          Slider(value: value, min: 0, max: 100, onChanged: onChanged),
        ],
      );
}

class ClubsView extends StatefulWidget {
  const ClubsView({super.key});
  @override
  State<ClubsView> createState() => _ClubsViewState();
}

class _ClubsViewState extends State<ClubsView> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final clubs = FootballData.clubs
        .where(
          (c) =>
              c.name.toLowerCase().contains(query.toLowerCase()) ||
              c.league.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Header(
            title: 'CLUB DATABASE',
            subtitle: 'EUROPEAN & INTERNATIONAL',
          ),
          const SizedBox(height: 18),
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search club or league',
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Squad database',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: FootballData.players
                .map((p) => SizedBox(width: 180, child: PlayerCard(player: p)))
                .toList(),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: clubs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => Container(
                width: 92,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.panel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.panelLight,
                      child: Text(
                        clubs[i].name.substring(0, 1),
                        style: const TextStyle(color: AppTheme.green),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      clubs[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LegendsView extends StatefulWidget {
  const LegendsView({super.key});
  @override
  State<LegendsView> createState() => _LegendsViewState();
}

class _LegendsViewState extends State<LegendsView> {
  String category = 'All legends';
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Header(title: 'LEGEND', subtitle: 'FOOTBALL HALL OF FAME'),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in const [
                'All legends',
                'Historical Icons',
                'Modern Legends',
                'Goalkeeping Legends',
                'Defenders',
                'Midfielders',
                'Forwards',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: category == c,
                    onSelected: (_) => setState(() => category = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: FootballData.legends
              .map(
                (p) => SizedBox(
                  width: 200,
                  height: 250,
                  child: PlayerCard(player: p),
                ),
              )
              .toList(),
        ),
      ],
    ),
  );
}

class SearchView extends StatefulWidget {
  const SearchView({super.key});
  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final players = [...FootballData.players, ...FootballData.legends]
        .where(
          (p) =>
              p.name.toLowerCase().contains(query.toLowerCase()) ||
              p.club.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();
    final clubs = FootballData.clubs
        .where((c) => c.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Header(
            title: 'DISCOVER',
            subtitle: 'PLAYERS · CLUBS · LEGENDS · FORMATIONS',
          ),
          const SizedBox(height: 18),
          TextField(
            onChanged: (v) => setState(() => query = v),
            autofocus: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search the football universe',
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: query.isEmpty
                ? const Center(
                    child: Text(
                      'Start typing to search players, clubs and legends',
                      style: TextStyle(color: Colors.white38),
                    ),
                  )
                : ListView(
                    children: [
                      if (clubs.isNotEmpty) ...[
                        const Text(
                          'CLUBS',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        for (final c in clubs)
                          ListTile(
                            leading: CircleAvatar(child: Text(c.name[0])),
                            title: Text(c.name),
                            subtitle: Text('${c.league} · ${c.country}'),
                          ),
                      ],
                      if (players.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'PLAYERS & LEGENDS',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        for (final p in players)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.panelLight,
                              child: Text(
                                p.number.toString(),
                                style: const TextStyle(color: AppTheme.green),
                              ),
                            ),
                            title: Text(p.name),
                            subtitle: Text('${p.club} · ${p.position}'),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
