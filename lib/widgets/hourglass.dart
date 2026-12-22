import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'panel_style.dart';

/// Two equal triangular chambers. A triangle's area scales as the square
/// of its height, so the upper fill occupies exactly the remaining fraction.
class Hourglass extends StatelessWidget {
  const Hourglass({
    super.key,
    required this.fraction,
    required this.color,
    required this.second,
  });
  final double fraction;
  final Color color;
  final int second;

  static double fillHeight(double fraction) =>
      math.sqrt(fraction.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 25,
    height: 36,
    child: CustomPaint(
      painter: _SandPainter(fillHeight(fraction), color, second),
    ),
  );
}

class _SandPainter extends CustomPainter {
  const _SandPainter(this.height, this.color, this.second);
  final double height;
  final Color color;
  final int second;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final frame =
        Paint()
          ..strokeWidth = 1.35
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..color = PanelStyle.muted;
    for (final sign in [-1.0, 1.0]) {
      final cup =
          Path()
            ..moveTo(-10, sign * 14)
            ..lineTo(-1, sign * 1.2)
            ..quadraticBezierTo(0, 0, 1, sign * 1.2)
            ..lineTo(10, sign * 14);
      canvas.drawPath(cup, frame);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, sign * 15.5),
            width: 24,
            height: 2.6,
          ),
          const Radius.circular(1.2),
        ),
        Paint()..color = PanelStyle.muted,
      );
    }
    final sand = Paint()..color = color;
    final w = 8 * height, h = 11 * height;
    final top =
        Path()
          ..moveTo(-w, -1.8 - h)
          ..lineTo(w, -1.8 - h)
          ..lineTo(0, -1.8)
          ..close();
    final bottom =
        Path()
          ..moveTo(-8, 12.8)
          ..lineTo(-w, 1.8 + h)
          ..lineTo(w, 1.8 + h)
          ..lineTo(8, 12.8)
          ..close();
    canvas.drawPath(top, sand);
    canvas.drawPath(bottom, sand);
    if (height > 0 && height < 1) {
      for (var i = 0; i < 3; i++) {
        final t = (i + (second % 4) / 4) / 3;
        canvas.drawCircle(Offset(0, -.9 + (2.7 + h) * t * t), .65, sand);
      }
    }
  }

  @override
  bool shouldRepaint(_SandPainter oldDelegate) =>
      height != oldDelegate.height ||
      color != oldDelegate.color ||
      second != oldDelegate.second;
}
