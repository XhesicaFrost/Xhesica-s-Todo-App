import 'package:flutter/material.dart';
import '../models/todo.dart';
import 'panel_style.dart';

/// A fixed silhouette for manual priority, independent of the deadline color.
class PriorityMark extends StatelessWidget {
  const PriorityMark(this.priority, {super.key, this.muted = false});

  final Priority priority;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    if (priority == Priority.notImportantNotUrgent) {
      return const SizedBox.shrink();
    }
    final width =
        priority.isUrgent ? (priority.isImportant ? 31.0 : 20.0) : 8.0;
    return Semantics(
      label: priority.displayName,
      child: CustomPaint(
        size: Size(width, 18),
        painter: _MarkPainter(
          priority,
          muted ? PanelStyle.muted : PanelStyle.text,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.priority, this.color);

  final Priority priority;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = color;
    if (priority.isUrgent) {
      final arrow =
          Path()
            ..moveTo(0, 1)
            ..lineTo(5.5, 1)
            ..lineTo(11, 9)
            ..lineTo(5.5, 17)
            ..lineTo(0, 17)
            ..lineTo(5.5, 9)
            ..close();
      canvas.drawPath(arrow, ink);
      canvas.drawPath(arrow.shift(const Offset(9, 0)), ink);
    }
    if (priority.isImportant) {
      final bang =
          Path()
            ..moveTo(2.5, 0)
            ..lineTo(8, 0)
            ..lineTo(5, 11.5)
            ..lineTo(1, 11.5)
            ..close()
            ..moveTo(.6, 13.5)
            ..lineTo(5.1, 13.5)
            ..lineTo(4.5, 18)
            ..lineTo(0, 18)
            ..close();
      canvas.drawPath(bang.shift(Offset(size.width - 8, 0)), ink);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      priority != old.priority || color != old.color;
}
