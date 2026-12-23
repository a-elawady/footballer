import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'football_data.dart';
import 'legend_models.dart';

class LegendsScreen extends StatelessWidget {
  const LegendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const categories = <String, String>{
      'Goalkeepers': 'GK',
      'Defenders': 'LB',
      'Midfielders': 'CM',
      'Wingers': 'RW',
      'Strikers': 'FW',
    };
    return Scaffold(
      backgroundColor: AppTheme.charcoal,
      appBar: AppBar(
        title: const Text(
          'LEGENDS',
          style: TextStyle(
            color: Color(0xFFD7B46A),
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          for (final entry in categories.entries)
            Builder(
              builder: (context) {
                final legends = FootballData.legends.where((p) {
                  if (entry.key == 'Strikers') {
                    return p.position == 'FW' || p.position == 'ST';
                  }
                  if (entry.key == 'Midfielders') {
                    return p.position == 'CM' || p.position == 'AM';
                  }
                  if (entry.key == 'Defenders') {
                    return p.position == 'LB' || p.position == 'CB';
                  }
                  if (entry.key == 'Wingers') {
                    return p.position == 'RW' || p.position == 'LW';
                  }
                  return p.position == 'GK';
                }).toList();
                if (legends.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 250,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: legends.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _LegendCard(player: legends[i]),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LegendCard extends StatelessWidget {
  final PlayerProfile player;
  const _LegendCard({required this.player});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LegendProfileScreen(player: player)),
      ),
      child: Container(
        width: 180,
        decoration: BoxDecoration(
          color: AppTheme.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFD7B46A).withValues(alpha: 0.18),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CachedNetworkImage(
                imageUrl: player.imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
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
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  Text(
                    '${player.nationality} · ${player.position}',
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

class LegendProfileScreen extends StatelessWidget {
  final PlayerProfile player;
  const LegendProfileScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.charcoal,
    appBar: AppBar(title: Text(player.name)),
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
                  imageUrl: player.imageUrl,
                  height: 360,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                player.name,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${player.nationality} · ${player.position} · #${player.number}',
                style: const TextStyle(
                  color: Color(0xFFD7B46A),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
