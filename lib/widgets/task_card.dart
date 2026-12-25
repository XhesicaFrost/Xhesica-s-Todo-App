import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';
import 'hourglass.dart';
import 'priority_mark.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.todo,
    required this.now,
    required this.onEdit,
    required this.onToggle,
    this.compact = false,
    this.finishing = false,
  });

  final Todo todo;
  final DateTime now;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final bool compact;
  final bool finishing;
  static const finishDuration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final deadline = Deadline(todo, now);
    final accent = PanelStyle.deadlineColor(deadline.left);
    final due = dueLabel(todo.dateTime, now);
    final description = todo.description.trim().replaceAll(RegExp(r'\s+'), ' ');
    const meta = TextStyle(color: PanelStyle.muted, fontSize: 12);
    final radius = BorderRadius.circular(16);
    final card = Material(
      color:
          finishing
              ? const Color(0xff17443c)
              : PanelStyle.taskSurface(deadline),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: finishing || todo.pinned ? PanelStyle.mint : PanelStyle.border,
        ),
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
                        fontFamily: PanelStyle.titleFont,
                        fontSize: compact ? 17.5 : 21,
                        height: 1.22,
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
                        todo.isDone || finishing
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 22,
                        color:
                            todo.isDone || finishing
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
    if (!finishing) return card;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: finishDuration,
          child: card,
          builder: (context, value, child) {
            final exit = const Interval(
              .4,
              1,
              curve: Curves.easeInCubic,
            ).transform(value);
            return Opacity(
              opacity: 1 - exit,
              child: Transform.scale(scale: 1 - .45 * exit, child: child),
            );
          },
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
              Expanded(
                child: Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (todo.pinned)
                      const Icon(
                        Icons.push_pin_rounded,
                        size: 14,
                        color: PanelStyle.mint,
                        semanticLabel: '已钉选',
                      ),
                    if (todo.repeat != null)
                      Tooltip(
                        message: '${todo.repeat!.frequency}重复',
                        child: const Icon(
                          Icons.repeat_rounded,
                          size: 15,
                          color: PanelStyle.mint,
                        ),
                      ),
                    if (todo.color != null)
                      CircleAvatar(radius: 4, backgroundColor: todo.color),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(due, style: meta, semanticsLabel: '$due 截止'),
                    ),
                  ],
                ),
              ),
              if (todo.priority != Priority.notImportantNotUrgent) ...[
                const SizedBox(width: 5),
                PriorityMark(todo.priority, muted: todo.isDone),
              ],
            ],
          ),
          if (compact) const Spacer() else const SizedBox(height: 10),
          if (!todo.isDone) ...[
            Row(
              children: [
                Semantics(
                  label: '剩余时间',
                  value: deadline.percent,
                  child: Hourglass(
                    fraction: deadline.remaining,
                    color: accent,
                    second: now.second,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _Countdown(deadline, accent),
                    ),
                  ),
                ),
              ],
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

class _Countdown extends StatelessWidget {
  const _Countdown(this.deadline, this.accent);
  final Deadline deadline;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final long = deadline.displayDuration.inDays > 0;
    final style = TextStyle(
      color: accent,
      fontFamily: PanelStyle.hudFont,
      fontWeight: FontWeight.w700,
      fontSize: long ? 20 : 24,
      height: 1.15,
    );
    return Semantics(
      label: deadline.label,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (deadline.overdue)
            Text(
              '已逾期',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w600,
                fontSize: 11,
                height: 1.05,
              ),
            ),
          if (long)
            Text(deadline.time, style: style)
          else
            // Chakra Petch uses proportional digits. Reserve a constant width
            // for each numeral so a ticking second cannot move the other digits.
            MediaQuery.withNoTextScaling(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in deadline.time.split(''))
                    SizedBox(
                      width: c == ':' ? 7 : 16,
                      child: Text(c, style: style, textAlign: TextAlign.center),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
