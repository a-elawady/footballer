import 'package:flutter/material.dart';

class FixedFootballPitch extends StatelessWidget {
  const FixedFootballPitch({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.68,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _FootballPitchPainter()),
                ),
                for (final position in _fourTwoFourPositions)
                  Positioned(
                    left: position.dx * width - 11,
                    top: position.dy * height - 11,
                    child: const _EmptyPositionMarker(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

const _fourTwoFourPositions = <Offset>[
  Offset(0.50, 0.90), // goalkeeper
  Offset(0.14, 0.68),
  Offset(0.38, 0.68),
  Offset(0.62, 0.68),
  Offset(0.86, 0.68), // defenders
  Offset(0.38, 0.48), Offset(0.62, 0.48), // midfielders
  Offset(0.15, 0.27), Offset(0.85, 0.27), // wide forwards
  Offset(0.38, 0.12), Offset(0.62, 0.12), // strikers
];

class _EmptyPositionMarker extends StatelessWidget {
  const _EmptyPositionMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
  }
}

class _FootballPitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pitch = Paint()..color = const Color(0xFF174F35);
    canvas.drawRect(Offset.zero & size, pitch);

    for (var i = 0; i < 12; i++) {
      final stripe = Paint()
        ..color = i.isEven ? const Color(0xFF19583B) : const Color(0xFF174F35);
      canvas.drawRect(
        Rect.fromLTWH(0, i * size.height / 12, size.width, size.height / 12),
        stripe,
      );
    }

    final white = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final inset = 10.0;
    final pitchRect = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    canvas.drawRect(pitchRect, white);

    canvas.drawLine(
      Offset(inset, size.height / 2),
      Offset(size.width - inset, size.height / 2),
      white,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.105,
      white,
    );

    final penaltyWidth = size.width * 0.62;
    final penaltyHeight = size.height * 0.16;
    final penaltyLeft = (size.width - penaltyWidth) / 2;

    canvas.drawRect(
      Rect.fromLTWH(penaltyLeft, inset, penaltyWidth, penaltyHeight),
      white,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        penaltyLeft,
        size.height - inset - penaltyHeight,
        penaltyWidth,
        penaltyHeight,
      ),
      white,
    );

    final goalAreaWidth = size.width * 0.34;
    final goalAreaHeight = size.height * 0.07;
    final goalAreaLeft = (size.width - goalAreaWidth) / 2;
    canvas.drawRect(
      Rect.fromLTWH(goalAreaLeft, inset, goalAreaWidth, goalAreaHeight),
      white,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        goalAreaLeft,
        size.height - inset - goalAreaHeight,
        goalAreaWidth,
        goalAreaHeight,
      ),
      white,
    );

    canvas.drawCircle(
      Offset(size.width / 2, inset + penaltyHeight * 0.62),
      2.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height - inset - penaltyHeight * 0.62),
      2.5,
      Paint()..color = Colors.white,
    );

    _drawCorner(canvas, Offset(inset, inset), 0, size.width * 0.065, white);
    _drawCorner(
      canvas,
      Offset(size.width - inset, inset),
      90,
      size.width * 0.065,
      white,
    );
    _drawCorner(
      canvas,
      Offset(inset, size.height - inset),
      270,
      size.width * 0.065,
      white,
    );
    _drawCorner(
      canvas,
      Offset(size.width - inset, size.height - inset),
      180,
      size.width * 0.065,
      white,
    );
  }

  void _drawCorner(
    Canvas canvas,
    Offset point,
    double degrees,
    double radius,
    Paint paint,
  ) {
    canvas.drawArc(
      Rect.fromCircle(center: point, radius: radius),
      degrees * 3.141592653589793 / 180,
      1.5707963267948966,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
