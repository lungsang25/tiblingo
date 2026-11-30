import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Small stylised Tibetan flag used as the course badge.
class TibetanFlag extends StatelessWidget {
  const TibetanFlag({super.key, this.width = 34});

  final double width;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(width * 0.14),
      child: SizedBox(
        width: width,
        height: width * 0.72,
        child: const CustomPaint(painter: _FlagPainter()),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFD62828),
    );
    final center = Offset(w * 0.5, h * 0.48);
    final blue = Paint()..color = const Color(0xFF1B3D9C);
    const rays = 12;
    for (var i = 0; i < rays; i++) {
      final a1 = (i / rays) * 2 * math.pi;
      final a2 = a1 + math.pi / rays;
      final r = w * 1.2;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + r * math.cos(a1), center.dy + r * math.sin(a1))
        ..lineTo(center.dx + r * math.cos(a2), center.dy + r * math.sin(a2))
        ..close();
      canvas.drawPath(path, blue);
    }
    final mountain = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.5, h * 0.52)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(mountain, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      w * 0.13,
      Paint()..color = const Color(0xFFFFD60A),
    );
    final border = Paint()..color = const Color(0xFFFFD60A);
    canvas.drawRect(Rect.fromLTWH(w * 0.93, 0, w * 0.07, h), border);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.92, w, h * 0.08), border);
  }

  @override
  bool shouldRepaint(_FlagPainter old) => false;
}
