import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../legends/football_data.dart';
import '../legends/legend_models.dart';
import 'lineup_state.dart';

class LineupManagerScreen extends ConsumerStatefulWidget {
  const LineupManagerScreen({super.key});

  @override
  ConsumerState<LineupManagerScreen> createState() =>
      _LineupManagerScreenState();
}

class _LineupManagerScreenState extends ConsumerState<LineupManagerScreen> {
  static const _teams = <_TeamChoice>[
    _TeamChoice(
      name: 'Manchester City',
      badgeUrl: 'https://crests.football-data.org/65.png',
    ),
    _TeamChoice(
      name: 'Liverpool',
      badgeUrl: 'https://crests.football-data.org/64.png',
    ),
    _TeamChoice(
      name: 'Real Madrid',
      badgeUrl: 'https://crests.football-data.org/86.png',
    ),
    _TeamChoice(
      name: 'FC Barcelona',
      badgeUrl: 'https://crests.football-data.org/81.png',
    ),
    _TeamChoice(
      name: 'Bayern Munich',
      badgeUrl: 'https://crests.football-data.org/5.png',
    ),
    _TeamChoice(
      name: 'Paris SG',
      badgeUrl: 'https://crests.football-data.org/524.png',
    ),
    _TeamChoice(
      name: 'Inter Milan',
      badgeUrl: 'https://crests.football-data.org/108.png',
    ),
    _TeamChoice(name: 'Argentina', flag: '🇦🇷', nationality: 'Argentina'),
    _TeamChoice(name: 'Brazil', flag: '🇧🇷', nationality: 'Brazil'),
    _TeamChoice(name: 'France', flag: '🇫🇷', nationality: 'France'),
    _TeamChoice(name: 'England', flag: '🏴', nationality: 'England'),
    _TeamChoice(name: 'Portugal', flag: '🇵🇹', nationality: 'Portugal'),
    _TeamChoice(name: 'Netherlands', flag: '🇳🇱', nationality: 'Netherlands'),
    _TeamChoice(name: 'Egypt', flag: '🇪🇬', nationality: 'Egypt'),
    _TeamChoice(name: 'Norway', flag: '🇳🇴', nationality: 'Norway'),
  ];

  bool _teamsTab = false;
  int _selectedTeam = 0;
  final _pitchKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(lineupProvider.notifier).restore());
  }

  List<PlayerProfile> get _hotPlayers => [
    ...FootballData.players,
    ...FootballData.legends,
  ];

  List<PlayerProfile> get _teamPlayers {
    final team = _teams[_selectedTeam];
    if (team.nationality != null) {
      return [
        ...FootballData.players,
        ...FootballData.legends,
      ].where((player) => player.nationality == team.nationality).toList();
    }
    return [
      ...FootballData.players,
      ...FootballData.legends,
    ].where((player) => player.club == team.name).toList();
  }

  List<PlayerProfile> get _visiblePlayers =>
      _teamsTab ? _teamPlayers : _hotPlayers;

  void _selectPlayer(PlayerProfile player) {
    ref.read(lineupProvider.notifier).addPlayer(player);
  }

  Offset _normalizedPitchPosition(Offset globalPosition) {
    final renderObject = _pitchKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return const Offset(0.5, 0.5);
    }
    final local = renderObject.globalToLocal(globalPosition);
    return Offset(
      (local.dx / renderObject.size.width).clamp(0.0, 1.0),
      (local.dy / renderObject.size.height).clamp(0.0, 1.0),
    );
  }

  void _movePlayer(int slot, Offset globalPosition) {
    ref
        .read(lineupProvider.notifier)
        .movePlayer(slot, _normalizedPitchPosition(globalPosition));
  }

  void _dropPlayer(PlayerProfile player, Offset globalPosition) {
    ref
        .read(lineupProvider.notifier)
        .addPlayer(player, position: _normalizedPitchPosition(globalPosition));
  }

  Future<void> _showPlayerActions(int index, PlayerProfile player) async {
    ref.read(lineupProvider.notifier).selectPlayer(player.id);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.panel,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                player.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Replace'),
              onTap: () => Navigator.pop(sheetContext, 'replace'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Player information'),
              onTap: () => Navigator.pop(sheetContext, 'info'),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Remove'),
              onTap: () => Navigator.pop(sheetContext, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    final controller = ref.read(lineupProvider.notifier);
    if (action == 'remove') {
      controller.removePlayer(index);
    } else if (action == 'replace') {
      final replacement = await showModalBottomSheet<PlayerProfile>(
        context: context,
        backgroundColor: AppTheme.panel,
        builder: (sheetContext) => SizedBox(
          height: 320,
          child: ListView(
            children: [
              for (final candidate in _hotPlayers.where(
                (item) => item.id != player.id,
              ))
                ListTile(
                  leading: CircleAvatar(
                    child: Text(candidate.number.toString()),
                  ),
                  title: Text(candidate.name),
                  subtitle: Text(candidate.position),
                  onTap: () => Navigator.pop(sheetContext, candidate),
                ),
            ],
          ),
        ),
      );
      if (mounted && replacement != null) {
        controller.replacePlayer(index, replacement);
      }
    } else if (action == 'info') {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(player.name),
          content: Text(
            '${player.nationality} · ${player.position} · #${player.number}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lineup = ref.watch(lineupProvider);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final screenWidth = MediaQuery.sizeOf(context).width;
    final panelHeight = screenWidth < 600 ? 232.0 : 252.0;
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sports_soccer,
                      color: AppTheme.green,
                      size: 21,
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        isArabic ? 'أساطير كرة القدم' : 'FOOTBALL LEGENDS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      '4 - 2 - 4',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const pitchRatio = 0.68;
                  final pitchWidth = math.min(
                    constraints.maxWidth - 24,
                    constraints.maxHeight * pitchRatio,
                  );
                  final pitchHeight = pitchWidth / pitchRatio;
                  return Center(
                    child: SizedBox(
                      key: _pitchKey,
                      width: pitchWidth,
                      height: pitchHeight,
                      child: KeyedSubtree(
                        key: const ValueKey('lineup-pitch'),
                        child: _TacticsPitch(
                          lineup: lineup,
                          onSlotTap: (index) {
                            final player = lineup.slots[index].player;
                            if (player == null) {
                              ref
                                  .read(lineupProvider.notifier)
                                  .selectSlot(index);
                            } else {
                              _showPlayerActions(index, player);
                            }
                          },
                          onPlayerDragStart: (index) => ref
                              .read(lineupProvider.notifier)
                              .selectSlot(index),
                          onPlayerDragEnd: (index) => ref
                              .read(lineupProvider.notifier)
                              .selectSlot(index),
                          onPlayerMove: _movePlayer,
                          onPlayerDrop: _dropPlayer,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              key: const ValueKey('selection-panel'),
              height: panelHeight,
              child: _SelectionPanel(
                teams: _teams,
                selectedTeam: _selectedTeam,
                teamsTab: _teamsTab,
                players: _visiblePlayers,
                lineup: lineup.slots.map((slot) => slot.player).toList(),
                selectedPlayerId: lineup.selectedPlayerId,
                onTabChanged: (value) => setState(() => _teamsTab = value),
                onTeamChanged: (index) => setState(() => _selectedTeam = index),
                onPlayerSelected: _selectPlayer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamChoice {
  final String name;
  final String? badgeUrl;
  final String? flag;
  final String? nationality;
  const _TeamChoice({
    required this.name,
    this.badgeUrl,
    this.flag,
    this.nationality,
  });
}

class _SelectionPanel extends StatelessWidget {
  final List<_TeamChoice> teams;
  final int selectedTeam;
  final bool teamsTab;
  final List<PlayerProfile> players;
  final List<PlayerProfile?> lineup;
  final String? selectedPlayerId;
  final ValueChanged<bool> onTabChanged;
  final ValueChanged<int> onTeamChanged;
  final ValueChanged<PlayerProfile> onPlayerSelected;

  const _SelectionPanel({
    required this.teams,
    required this.selectedTeam,
    required this.teamsTab,
    required this.players,
    required this.lineup,
    required this.selectedPlayerId,
    required this.onTabChanged,
    required this.onTeamChanged,
    required this.onPlayerSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 600;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF111816),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isCompact ? 12 : 20,
          9,
          isCompact ? 12 : 20,
          8,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 34,
              child: Row(
                children: [
                  _PanelTab(
                    label: 'HOT',
                    active: !teamsTab,
                    onTap: () => onTabChanged(false),
                  ),
                  const SizedBox(width: 10),
                  _PanelTab(
                    label: 'TEAMS',
                    active: teamsTab,
                    onTap: () => onTabChanged(true),
                  ),
                  const Spacer(),
                  Text(
                    '${lineup.whereType<PlayerProfile>().length}/11',
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 11,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 66,
              child: ListView.separated(
                key: const ValueKey('team-selector'),
                scrollDirection: Axis.horizontal,
                itemCount: teams.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => _TeamTile(
                  team: teams[index],
                  selected: index == selectedTeam,
                  compact: isCompact,
                  onTap: () => onTeamChanged(index),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Expanded(
              child: players.isEmpty
                  ? const Center(
                      child: Text(
                        'No players available for this team',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                    )
                  : ListView.separated(
                      key: const ValueKey('player-selector'),
                      scrollDirection: Axis.horizontal,
                      itemCount: players.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 9),
                      itemBuilder: (context, index) {
                        final player = players[index];
                        return _PlayerTile(
                          player: player,
                          selected:
                              selectedPlayerId == player.id ||
                              lineup.any((item) => item?.id == player.id),
                          compact: isCompact,
                          onTap: () => onPlayerSelected(player),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PanelTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    key: ValueKey('tab-${label.toLowerCase()}'),
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      height: 34,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : Colors.white54,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 0.7,
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: active ? 24 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: AppTheme.green,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TeamTile extends StatelessWidget {
  final _TeamChoice team;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;
  const _TeamTile({
    required this.team,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final side = selected ? AppTheme.green : Colors.transparent;
    return InkWell(
      key: ValueKey('team-${team.name}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: compact ? 76 : 92,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.green.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: side.withValues(alpha: selected ? 0.5 : 0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 34,
              child: team.badgeUrl != null
                  ? CachedNetworkImage(
                      imageUrl: team.badgeUrl!,
                      fit: BoxFit.contain,
                      errorWidget: (_, _, _) => const Icon(
                        Icons.shield_outlined,
                        color: Colors.white54,
                        size: 26,
                      ),
                    )
                  : Center(
                      child: Text(
                        team.flag ?? '⚽',
                        style: const TextStyle(fontSize: 23),
                      ),
                    ),
            ),
            const SizedBox(height: 3),
            Text(
              team.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? Colors.white : Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final PlayerProfile player;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;
  const _PlayerTile({
    required this.player,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = InkWell(
      key: ValueKey('player-${player.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: compact ? 66 : 78,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: compact ? 42 : 48,
              height: compact ? 42 : 48,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? AppTheme.green
                      : Colors.white.withValues(alpha: 0.14),
                  width: selected ? 2 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppTheme.green.withValues(alpha: 0.14),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: CachedNetworkImage(
                  imageUrl: player.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) =>
                      const ColoredBox(color: AppTheme.panelLight),
                  errorWidget: (_, _, _) => const ColoredBox(
                    color: AppTheme.panelLight,
                    child: Icon(
                      Icons.person_outline,
                      color: Colors.white38,
                      size: 23,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              player.name.split(' ').last,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: selected ? AppTheme.green : Colors.white,
              ),
            ),
            Text(
              player.position,
              style: const TextStyle(fontSize: 9, color: Colors.white38),
            ),
          ],
        ),
      ),
    );
    return Draggable<PlayerProfile>(
      data: player,
      maxSimultaneousDrags: 1,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: onTap,
      feedback: Material(
        color: Colors.transparent,
        child: _PlayerDragPreview(player: player),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: tile),
      child: tile,
    );
  }
}

class _PlayerDragPreview extends StatelessWidget {
  final PlayerProfile player;
  const _PlayerDragPreview({required this.player});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 54,
    child: Column(
      children: [
        ClipOval(
          child: CachedNetworkImage(
            imageUrl: player.imageUrl,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) =>
                const CircleAvatar(child: Icon(Icons.person_outline)),
          ),
        ),
        Text(
          player.name.split(' ').last,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 9),
        ),
      ],
    ),
  );
}

class _TacticsPitch extends StatelessWidget {
  final LineupState lineup;
  final ValueChanged<int> onSlotTap;
  final ValueChanged<int> onPlayerDragStart;
  final ValueChanged<int> onPlayerDragEnd;
  final void Function(int slot, Offset globalPosition) onPlayerMove;
  final void Function(PlayerProfile player, Offset globalPosition) onPlayerDrop;
  const _TacticsPitch({
    required this.lineup,
    required this.onSlotTap,
    required this.onPlayerDragStart,
    required this.onPlayerDragEnd,
    required this.onPlayerMove,
    required this.onPlayerDrop,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = constraints.maxHeight;
      return DragTarget<PlayerProfile>(
        onWillAcceptWithDetails: (_) => true,
        onAcceptWithDetails: (details) =>
            onPlayerDrop(details.data, details.offset),
        builder: (context, candidates, rejected) => ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _PremiumPitchPainter()),
              ),
              if (candidates.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: AppTheme.green, width: 2),
                        color: AppTheme.green.withValues(alpha: 0.04),
                      ),
                    ),
                  ),
                ),
              for (var index = 0; index < lineup.slots.length; index++)
                Positioned(
                  left: lineup.slots[index].position.dx * width - 24,
                  top: lineup.slots[index].position.dy * height - 24,
                  child: _PitchMarker(
                    key: ValueKey(
                      'pitch-slot-$index-${lineup.slots[index].player?.id ?? 'empty'}',
                    ),
                    player: lineup.slots[index].player,
                    role: _roles[index],
                    active:
                        lineup.activeSlot == index ||
                        lineup.selectedPlayerId ==
                            lineup.slots[index].player?.id,
                    onTap: () => onSlotTap(index),
                    onPanStart: lineup.slots[index].player == null
                        ? null
                        : () => onPlayerDragStart(index),
                    onPanUpdate: lineup.slots[index].player == null
                        ? null
                        : (position) => onPlayerMove(index, position),
                    onPanEnd: lineup.slots[index].player == null
                        ? null
                        : () => onPlayerDragEnd(index),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

const _roles = <String>[
  'GK',
  'LB',
  'CB',
  'CB',
  'RB',
  'CM',
  'CM',
  'LW',
  'RW',
  'ST',
  'ST',
];

class _PitchMarker extends StatelessWidget {
  final PlayerProfile? player;
  final String role;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onPanStart;
  final ValueChanged<Offset>? onPanUpdate;
  final VoidCallback? onPanEnd;
  const _PitchMarker({
    super.key,
    required this.player,
    required this.role,
    required this.active,
    required this.onTap,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: player == null ? null : ValueKey('pitch-player-${player!.id}'),
    behavior: HitTestBehavior.opaque,
    supportedDevices: {PointerDeviceKind.mouse, PointerDeviceKind.touch},
    onTap: onTap,
    onPanStart: onPanStart == null ? null : (_) => onPanStart!(),
    onPanUpdate: onPanUpdate == null
        ? null
        : (details) => onPanUpdate!(details.globalPosition),
    onPanEnd: onPanEnd == null ? null : (_) => onPanEnd!(),
    child: SizedBox(
      width: 48,
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(
                alpha: active && player == null ? 0.16 : 0.08,
              ),
              border: Border.all(
                color: active
                    ? AppTheme.green
                    : Colors.white.withValues(alpha: 0.72),
                width: active ? 2 : 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: player == null
                  ? const Center(
                      child: Icon(Icons.add, color: Colors.white, size: 18),
                    )
                  : CachedNetworkImage(
                      key: ValueKey('placed-${player!.id}'),
                      imageUrl: player!.imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => const Center(
                        child: Icon(
                          Icons.person_outline,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            player?.name.split(' ').last ?? role,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PremiumPitchPainter extends CustomPainter {
  const _PremiumPitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..color = const Color(0xFF155439));
    for (var stripe = 0; stripe < 14; stripe++) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          stripe * size.height / 14,
          size.width,
          size.height / 14,
        ),
        Paint()
          ..color = stripe.isEven
              ? const Color(0xFF1A6040)
              : const Color(0xFF155439),
      );
    }
    for (var i = 0; i < 90; i++) {
      final y = (i * 37.0) % size.height;
      final x = (i * 61.0) % size.width;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 9 + (i % 7), y - 2),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.018)
          ..strokeWidth = 1,
      );
    }

    final mark = Paint()
      ..color = Colors.white.withValues(alpha: 0.86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final left = 9.0;
    final top = 9.0;
    final right = size.width - 9.0;
    final bottom = size.height - 9.0;
    canvas.drawRect(Rect.fromLTRB(left, top, right, bottom), mark);
    canvas.drawLine(
      Offset(left, size.height / 2),
      Offset(right, size.height / 2),
      mark,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.105,
      mark,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      2.1,
      Paint()..color = Colors.white.withValues(alpha: 0.86),
    );

    final penaltyWidth = size.width * 0.62;
    final penaltyHeight = size.height * 0.145;
    final penaltyLeft = (size.width - penaltyWidth) / 2;
    final box = Rect.fromLTWH(penaltyLeft, top, penaltyWidth, penaltyHeight);
    final otherBox = Rect.fromLTWH(
      penaltyLeft,
      bottom - penaltyHeight,
      penaltyWidth,
      penaltyHeight,
    );
    canvas.drawRect(box, mark);
    canvas.drawRect(otherBox, mark);

    final goalWidth = size.width * 0.34;
    final goalHeight = size.height * 0.055;
    final goalLeft = (size.width - goalWidth) / 2;
    canvas.drawRect(Rect.fromLTWH(goalLeft, top, goalWidth, goalHeight), mark);
    canvas.drawRect(
      Rect.fromLTWH(goalLeft, bottom - goalHeight, goalWidth, goalHeight),
      mark,
    );

    final spotPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    final spotTop = top + penaltyHeight * 0.70;
    final spotBottom = bottom - penaltyHeight * 0.70;
    canvas.drawCircle(Offset(size.width / 2, spotTop), 2, spotPaint);
    canvas.drawCircle(Offset(size.width / 2, spotBottom), 2, spotPaint);
    final arcRadius = size.width * 0.12;
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width / 2, spotTop),
        radius: arcRadius,
      ),
      0.15,
      math.pi - 0.3,
      false,
      mark,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width / 2, spotBottom),
        radius: arcRadius,
      ),
      math.pi + 0.15,
      math.pi - 0.3,
      false,
      mark,
    );

    final cornerRadius = size.width * 0.055;
    for (final x in [left, right]) {
      for (final y in [top, bottom]) {
        final rect = Rect.fromCircle(
          center: Offset(x, y),
          radius: cornerRadius,
        );
        final start = x == left
            ? (y == top ? 0.0 : -math.pi / 2)
            : (y == top ? math.pi / 2 : math.pi);
        canvas.drawArc(rect, start, math.pi / 2, false, mark);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
