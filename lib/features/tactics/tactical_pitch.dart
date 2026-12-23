import 'package:flutter/material.dart';

import '../legends/legend_models.dart';

class TacticalPitch extends StatefulWidget {
  final List<PlayerProfile> players;
  final String formation;
  const TacticalPitch({
    super.key,
    required this.players,
    required this.formation,
  });

  @override
  State<TacticalPitch> createState() => _TacticalPitchState();
}

class _TacticalPitchState extends State<TacticalPitch> {
  late Map<String, Offset> positions;

  @override
  void initState() {
    super.initState();
    positions = _formationPositions(widget.formation);
  }

  @override
  void didUpdateWidget(TacticalPitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.formation != widget.formation) {
      positions = _formationPositions(widget.formation);
    }
  }

  Map<String, Offset> _formationPositions(String formation) {
    final attack = const [Offset(.5, .08), Offset(.18, .17), Offset(.82, .17)];
    final mids433 = const [Offset(.5, .36), Offset(.23, .38), Offset(.77, .38)];
    final back = const [
      Offset(.12, .66),
      Offset(.36, .62),
      Offset(.64, .62),
      Offset(.88, .66),
    ];
    final keeper = const Offset(.5, .88);
    final mid4231 = const [Offset(.34, .51), Offset(.66, .51), Offset(.5, .25)];

    if (formation == '4-2-3-1') {
      return {
        'GK': keeper,
        'RB': back[3],
        'RCB': back[2],
        'LCB': back[1],
        'LB': back[0],
        'DM1': const Offset(.38, .52),
        'DM2': const Offset(.62, .52),
        'RW': const Offset(.82, .27),
        'CAM': mid4231[2],
        'LW': const Offset(.18, .27),
        'ST': attack[0],
      };
    }
    return {
      'GK': keeper,
      'RB': back[3],
      'RCB': back[2],
      'LCB': back[1],
      'LB': back[0],
      'RM': mids433[2],
      'CM': mids433[0],
      'LM': mids433[1],
      'RW': attack[2],
      'ST': attack[0],
      'LW': attack[1],
    };
  }

  @override
  Widget build(BuildContext context) {
    final order = positions.keys.toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: CustomPaint(painter: _PitchPainter())),
            for (var i = 0; i < order.length && i < widget.players.length; i++)
              Positioned(
                left: (positions[order[i]]!.dx * w) - 35,
                top: (positions[order[i]]!.dy * h) - 38,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      final current = positions[order[i]]!;
                      positions[order[i]] = Offset(
                        ((current.dx * w + details.delta.dx).clamp(
                              25,
                              w - 25,
                            )) /
                            w,
                        ((current.dy * h + details.delta.dy).clamp(
                              25,
                              h - 25,
                            )) /
                            h,
                      );
                    });
                  },
                  child: _PitchPlayer(
                    player: widget.players[i],
                    role: order[i],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PitchPlayer extends StatelessWidget {
  final PlayerProfile player;
  final String role;
  const _PitchPlayer({required this.player, required this.role});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 70,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF6DFF8A),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .35),
                  blurRadius: 10,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '${player.number}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Colors.black,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              player.name.split(' ').last,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grass = Paint()..color = const Color(0xFF153D2A);
    canvas.drawRect(Offset.zero & size, grass);
    for (var i = 0; i < 10; i++) {
      final stripe = Paint()
        ..color = i.isEven ? const Color(0xFF1A4932) : const Color(0xFF17452F);
      canvas.drawRect(
        Rect.fromLTWH(i * size.width / 10, 0, size.width / 10, size.height),
        stripe,
      );
    }
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(
      Offset(12, 12) & Size(size.width - 24, size.height - 24),
      line,
    );
    canvas.drawLine(
      Offset(12, size.height / 2),
      Offset(size.width - 12, size.height / 2),
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * .09,
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .28, 12, size.width * .44, size.height * .15),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .36, 12, size.width * .28, size.height * .065),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .28,
        size.height * .73,
        size.width * .44,
        size.height * .15,
      ),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .36,
        size.height * .865,
        size.width * .28,
        size.height * .065,
      ),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
