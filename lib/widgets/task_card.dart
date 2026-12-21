import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.todo,
    required this.now,
    required this.onEdit,
    required this.onToggle,
    this.featured = false,
  });

  final Todo todo;
  final DateTime now;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final bool featured;

  Color _accent(Deadline deadline) {
    if (deadline.overdue) {
      return featured ? const Color(0xffff9699) : const Color(0xffbe334c);
    }
    if (deadline.left < const Duration(days: 1)) {
      return featured ? const Color(0xffffc17e) : const Color(0xffad500e);
    }
    if (deadline.left >= const Duration(days: 7)) {
      return featured ? const Color(0xff67dfcc) : const Color(0xff00786f);
    }
    return featured ? const Color(0xffc3b6ff) : const Color(0xff5943d6);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final deadline = Deadline(todo, now);
    final accent = _accent(deadline);
    final ink = featured ? Colors.white : colors.onSurface;
    final subtle = featured ? const Color(0xffd3d1e6) : colors.onSurfaceVariant;
    final due = '${dueLabel(todo.dateTime, now)} 截止';
    final description = todo.description.trim().replaceAll(RegExp(r'\s+'), ' ');
    final timerStyle = TextStyle(
      color: accent,
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w700,
      fontSize: 15,
    );
    final metaStyle = TextStyle(color: subtle, fontSize: 13);
    final radius = BorderRadius.circular(featured ? 22 : 18);
    return Material(
      color: featured ? const Color(0xff24223e) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side:
            featured
                ? BorderSide.none
                : const BorderSide(color: Color(0xffe7e8f0)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onEdit,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            featured ? 20 : 16,
            featured ? 12 : 6,
            featured ? 20 : 16,
            featured ? 19 : 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (todo.color != null) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: todo.color,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink.withValues(alpha: .18)),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (todo.priority != Priority.notImportantNotUrgent) ...[
                    Tooltip(
                      message: todo.priority.displayName,
                      child: Icon(
                        todo.priority.icon,
                        color: todo.priority.color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      todo.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: featured ? 20 : 17,
                        color: todo.isDone ? subtle : ink,
                        decoration:
                            todo.isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  IconButton(
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.zero,
                    tooltip: todo.isDone ? '重新开启任务' : '完成任务',
                    onPressed: onToggle,
                    icon: Icon(
                      todo.isDone
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color:
                          todo.isDone
                              ? colors.primary
                              : featured
                              ? Colors.white70
                              : const Color(0xff9195aa),
                      size: 25,
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: metaStyle,
                  ),
                ),
              if (featured) ...[
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(deadline.overdue ? '已逾期' : '剩余', style: timerStyle),
                      const SizedBox(width: 10),
                      Text(
                        deadline.time,
                        style: timerStyle.copyWith(
                          fontSize: 40,
                          height: 1.2,
                          letterSpacing: -.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else
                _Pair(
                  left: Text(due, style: metaStyle),
                  right: Text(
                    deadline.label,
                    style: todo.isDone ? metaStyle : timerStyle,
                  ),
                ),
              if (!todo.isDone) ...[
                if (!featured) const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: deadline.remaining,
                  color:
                      featured
                          ? accent
                          : deadline.left < const Duration(days: 1)
                          ? const Color(0xfff39a46)
                          : Color.lerp(accent, Colors.white, .16),
                  backgroundColor:
                      featured ? Colors.white24 : const Color(0xffedeef5),
                  minHeight: featured ? 8 : 6,
                  borderRadius: BorderRadius.circular(12),
                  semanticsLabel: '剩余时间',
                  semanticsValue: deadline.percent,
                ),
                if (featured) ...[
                  const SizedBox(height: 12),
                  _Pair(
                    left: Text(due, style: metaStyle),
                    right: Text(deadline.percent, style: metaStyle),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({required this.left, required this.right});
  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [left, right],
    ),
  );
}
