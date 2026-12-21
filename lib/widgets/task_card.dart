import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.todo,
    required this.now,
    required this.onEdit,
    required this.onToggle,
    this.compact = false,
  });

  final Todo todo;
  final DateTime now;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final deadline = Deadline(todo, now);
    final accent = Horizon.of(deadline.left).color;
    final due = dueLabel(todo.dateTime, now);
    final description = todo.description.trim().replaceAll(RegExp(r'\s+'), ' ');
    const meta = TextStyle(color: PanelStyle.muted, fontSize: 12);
    final radius = BorderRadius.circular(16);
    return Material(
      color: PanelStyle.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: PanelStyle.border),
      ),
      child: InkWell(
        onTap: onEdit,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 0, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      todo.title,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: TextStyle(
                        color: todo.isDone ? PanelStyle.muted : PanelStyle.text,
                        decoration:
                            todo.isDone ? TextDecoration.lineThrough : null,
                        fontSize: compact ? 14.5 : 17,
                        height: 1.32,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 48,
                    child: IconButton(
                      alignment: Alignment.center,
                      padding: EdgeInsets.zero,
                      tooltip: todo.isDone ? '重新开启任务' : '完成任务',
                      onPressed: onToggle,
                      icon: Icon(
                        todo.isDone
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 22,
                        color:
                            todo.isDone
                                ? PanelStyle.mint
                                : const Color(0xff8b99ac),
                      ),
                    ),
                  ),
                ],
              ),
              if (compact)
                Expanded(
                  child: _details(deadline, description, due, meta, accent),
                )
              else
                _details(deadline, description, due, meta, accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _details(
    Deadline deadline,
    String description,
    String due,
    TextStyle meta,
    Color accent,
  ) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact && description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                description,
                style: meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          Row(
            children: [
              if (todo.repeat != null) ...[
                Tooltip(
                  message: '${todo.repeat!.frequency}重复',
                  child: const Icon(
                    Icons.repeat_rounded,
                    size: 15,
                    color: PanelStyle.mint,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              if (todo.color != null) ...[
                CircleAvatar(radius: 4, backgroundColor: todo.color),
                const SizedBox(width: 6),
              ],
              if (todo.priority != Priority.notImportantNotUrgent) ...[
                Tooltip(
                  message: todo.priority.displayName,
                  child: Icon(
                    todo.priority.icon,
                    color: todo.priority.color,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Expanded(
                child: Text(
                  due,
                  style: meta,
                  semanticsLabel: '$due 截止',
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (compact) const Spacer() else const SizedBox(height: 10),
          if (!todo.isDone) ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (deadline.overdue)
                    Text(
                      '逾期',
                      semanticsLabel: '',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    )
                  else
                    Icon(
                      Icons.hourglass_bottom_rounded,
                      size: 15,
                      color: accent,
                    ),
                  const SizedBox(width: 5),
                  Text(
                    deadline.time,
                    semanticsLabel: deadline.label,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w600,
                      fontFeatures: PanelStyle.digits,
                      fontSize: deadline.left.abs().inDays > 0 ? 19 : 23,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: '剩余时间',
              value: deadline.percent,
              child: SizedBox(
                width: double.infinity,
                height: 7,
                child: CustomPaint(
                  painter: _TimeBar(deadline.remaining, accent),
                ),
              ),
            ),
          ] else
            const Text(
              '已完成',
              style: TextStyle(
                color: PanelStyle.mint,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeBar extends CustomPainter {
  const _TimeBar(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    final count = (size.width / 9).round().clamp(1, 40);
    final step = (size.width + gap) / count;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH(i * step, 0, step - gap, size.height);
      final segment = RRect.fromRectAndRadius(rect, const Radius.circular(1.5));
      paint.color = PanelStyle.track;
      canvas.drawRRect(segment, paint);
      final fraction = (value * count - i).clamp(0.0, 1.0);
      if (fraction == 0) continue;
      paint.color = color;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(rect.left, 0, rect.width * fraction, size.height),
      );
      canvas.drawRRect(segment, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TimeBar oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}
