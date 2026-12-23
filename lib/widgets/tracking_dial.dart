import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';
import 'priority_mark.dart';

class TrackingDial extends StatelessWidget {
  const TrackingDial({
    super.key,
    required this.deadline,
    required this.now,
    required this.hasLate,
    required this.onEdit,
    required this.onSwitch,
  });

  final Deadline? deadline;
  final DateTime now;
  final bool hasLate;
  final ValueChanged<Todo> onEdit;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    final task = deadline?.todo;
    final pinned = task?.pinned ?? false;
    final accent =
        deadline == null
            ? PanelStyle.text
            : PanelStyle.deadlineColor(deadline!.left);
    return InkWell(
      onTap: task == null ? null : () => onEdit(task),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 0),
        child: LayoutBuilder(
          builder: (context, box) {
            final size = math.min(166.0, box.maxWidth * .46);
            return Row(
              children: [
                SizedBox.square(
                  dimension: size,
                  child: _Face(now, deadline, size, accent),
                ),
                SizedBox(width: box.maxWidth * .045),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pinned ? '当前追踪' : '自动追踪',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: PanelStyle.mint,
                              ),
                            ),
                          ),
                          if (onSwitch != null)
                            TextButton.icon(
                              onPressed: onSwitch,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(44, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                foregroundColor: PanelStyle.muted,
                              ),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                '切换',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task?.title ?? (hasLate ? '仅剩逾期任务' : '暂无待办任务'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: PanelStyle.titleFont,
                                fontSize: 19.5,
                                height: 1.22,
                              ),
                            ),
                          ),
                          if (task != null &&
                              task.priority !=
                                  Priority.notImportantNotUrgent) ...[
                            const SizedBox(width: 6),
                            PriorityMark(task.priority),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      _timeLine(
                        false,
                        '现在',
                        '${two(now.hour)}:${two(now.minute)}',
                        PanelStyle.mint,
                      ),
                      const SizedBox(height: 4),
                      if (task != null)
                        _timeLine(
                          true,
                          '截止',
                          dueLabel(task.dateTime, now),
                          accent,
                        )
                      else
                        Text(
                          hasLate ? '可切换至逾期任务' : '添加任务后开始计时',
                          style: const TextStyle(
                            fontSize: 12,
                            color: PanelStyle.muted,
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _timeLine(bool due, String label, String value, Color color) => Row(
    children: [
      Transform.rotate(
        angle: due ? math.pi / 4 : 0,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: due ? BoxShape.rectangle : BoxShape.circle,
            border: due ? null : Border.all(color: color, width: 2),
            color: due ? color : null,
          ),
        ),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: const TextStyle(color: PanelStyle.muted, fontSize: 12),
      ),
      const SizedBox(width: 4),
      Expanded(
        child: Align(
          alignment: Alignment.centerRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: PanelStyle.hudFont,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: due ? color : PanelStyle.text,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Face extends StatelessWidget {
  const _Face(this.now, this.deadline, this.size, this.accent);
  final Color accent;
  final double size;
  final DateTime now;
  final Deadline? deadline;

  String _duration() {
    final d = deadline!.displayDuration;
    final seconds = d.inSeconds;
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours > 0) return '${d.inHours}h ${two(d.inMinutes % 60)}m';
    return '${d.inMinutes}m ${two(seconds % 60)}s';
  }

  @override
  Widget build(BuildContext context) {
    final late = deadline?.overdue ?? false;
    return Semantics(
      label: deadline?.label ?? '暂无追踪任务',
      excludeSemantics: true,
      child: CustomPaint(
        painter: _ClockPainter(now, deadline?.todo.dateTime, accent),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: (1 - 68 / size).clamp(.4, .54),
            heightFactor: .54,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (deadline != null)
                    Text(
                      late ? '已逾期' : '还剩',
                      style: TextStyle(
                        fontSize: 13,
                        color: late ? accent : PanelStyle.muted,
                      ),
                    ),
                  Text(
                    deadline == null ? '—' : _duration(),
                    style: TextStyle(
                      fontFamily: PanelStyle.hudFont,
                      fontWeight: FontWeight.w700,
                      fontSize: 25,
                      color: accent,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Local midnight is at the top. One turn always represents 24 clock hours.
class _ClockPainter extends CustomPainter {
  const _ClockPainter(this.now, this.due, this.accent);
  final Color accent;
  final DateTime now;
  final DateTime? due;
  static const turn = math.pi * 2;

  double _angle(DateTime time) =>
      ((time.hour * 3600 + time.minute * 60 + time.second) / 86400 - .25) *
      turn;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 7;
    final start = _angle(now);
    final delta = due?.difference(now);
    const day = Duration(hours: 24);
    final multiDay = delta != null && delta > day;
    final circle = Rect.fromCircle(center: center, radius: r);
    final ring =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..color =
              multiDay
                  ? Color.lerp(PanelStyle.track, accent, .52)!
                  : PanelStyle.track;
    canvas.drawCircle(center, r, ring);
    final tick = Paint()..style = PaintingStyle.stroke;
    for (int i = 0; i < 96; i++) {
      final a = (i / 96 - .25) * turn;
      final major = i % 4 == 0;
      tick
        ..color = major ? PanelStyle.muted : const Color(0xff485565)
        ..strokeWidth = major ? 1.5 : 1;
      canvas.drawLine(
        center + Offset.fromDirection(a, r - 5),
        center + Offset.fromDirection(a, r - (major ? 10 : 7.5)),
        tick,
      );
      if (i % 24 == 0) {
        final label = TextPainter(
          text: TextSpan(
            text: two(i ~/ 4),
            style: TextStyle(
              fontSize: r < 60 ? 10 : 11,
              fontFamily: PanelStyle.hudFont,
              fontWeight: FontWeight.w700,
              color: PanelStyle.muted,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(
          canvas,
          center +
              Offset.fromDirection(a, r - 17) -
              label.size.center(Offset.zero),
        );
        label.dispose();
      }
    }
    var near = false;
    if (delta != null && delta >= -day) {
      final end = _angle(due!);
      // A tinted ring stands for whole days. The bright arc shows the
      // remainder, or the entire time left once we hit the final 24 hours.
      final arc = multiDay ? delta - Duration(days: delta.inDays) : delta;
      if (arc > Duration.zero) {
        canvas.drawArc(
          circle,
          start,
          turn * (arc.inMicroseconds / Duration.microsecondsPerDay),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = accent
            ..strokeWidth = ring.strokeWidth,
        );
      }
      // Move the two markers apart even on exact multiples of 24 hours.
      near = math.cos(start - end) > .98;
      final marker = center + Offset.fromDirection(end, near ? r - 7 : r);
      canvas.save();
      canvas.translate(marker.dx, marker.dy);
      canvas.rotate(math.pi / 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          near
              ? const Rect.fromLTWH(-3.5, -3.5, 7, 7)
              : const Rect.fromLTWH(-5, -5, 10, 10),
          const Radius.circular(1.3),
        ),
        Paint()..color = accent,
      );
      canvas.restore();
    }
    final tip = center + Offset.fromDirection(start, near ? r + 3 : r);
    canvas.drawCircle(tip, 5, Paint()..color = PanelStyle.mint);
    canvas.drawCircle(tip, 2.6, Paint()..color = PanelStyle.surface);
  }

  @override
  bool shouldRepaint(_ClockPainter oldDelegate) =>
      oldDelegate.now != now ||
      oldDelegate.due != due ||
      oldDelegate.accent != accent;
}
