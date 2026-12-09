import 'package:flutter/material.dart';

/// Official 4-color Google "G" brand mark rendered crisply via CustomPainter.
class GoogleLogoIcon extends StatelessWidget {
  final double size;

  const GoogleLogoIcon({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final stroke = s * 0.21;
    final radius = (s - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    const pi = 3.141592653589793;
    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    canvas.drawArc(rect, -pi * 0.82, pi * 0.62, false, arcPaint(const Color(0xFFEA4335)));
    // Yellow left arc
    canvas.drawArc(rect, pi * 0.72, pi * 0.48, false, arcPaint(const Color(0xFFFBBC05)));
    // Green bottom arc
    canvas.drawArc(rect, pi * 0.14, pi * 0.60, false, arcPaint(const Color(0xFF34A853)));
    // Blue right-bottom arc
    canvas.drawArc(rect, -0.04, pi * 0.22, false, arcPaint(const Color(0xFF4285F4)));

    // Blue horizontal crossbar
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        s * 0.50,
        s * 0.50 - stroke * 0.48,
        s * 0.48,
        stroke * 0.96,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Official 4-color Microsoft logo rendered crisply via CustomPainter.
class MicrosoftLogoIcon extends StatelessWidget {
  final double size;

  const MicrosoftLogoIcon({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MicrosoftLogoPainter(),
    );
  }
}

class _MicrosoftLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final gap = s * 0.09;
    final tile = (s - gap) / 2;

    final colors = [
      (0.0, 0.0, const Color(0xFFF25022)), // Top-left red-orange
      (tile + gap, 0.0, const Color(0xFF7FBA00)), // Top-right green
      (0.0, tile + gap, const Color(0xFF00A4EF)), // Bottom-left blue
      (tile + gap, tile + gap, const Color(0xFFFFB900)), // Bottom-right yellow
    ];

    for (final (x, y, color) in colors) {
      canvas.drawRect(
        Rect.fromLTWH(x, y, tile, tile),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
