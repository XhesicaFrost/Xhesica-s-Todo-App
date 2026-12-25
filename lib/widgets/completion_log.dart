import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';

/// Indexed once per board change, outside the one-second clock builder.
class CompletionHistory {
  CompletionHistory(Iterable<Todo> completed) {
    for (final task in completed) {
      final at = task.completedAt;
      final day = at == null ? null : DateUtils.dateOnly(at);
      (byDay[day] ??= []).add(task);
    }
  }

  final byDay = <DateTime?, List<Todo>>{};
  int countToday(DateTime now) => byDay[DateUtils.dateOnly(now)]?.length ?? 0;

  List<Todo> entries(DateTime? filter) {
    final items =
        filter == null
            ? byDay.values.expand((group) => group).toList()
            : [...?byDay[filter]];
    return items..sort((a, b) {
      final first = a.completedAt;
      final second = b.completedAt;
      if (first == null) return second == null ? 0 : 1;
      if (second == null) return -1;
      return second.compareTo(first);
    });
  }
}

class CompletionLog extends StatelessWidget {
  const CompletionLog({
    super.key,
    required this.entries,
    required this.today,
    required this.onEdit,
    required this.onReopen,
    required this.onTrash,
  });

  final List<Todo> entries;
  final DateTime today;
  final ValueChanged<Todo> onEdit;
  final ValueChanged<Todo> onReopen;
  final ValueChanged<Todo> onTrash;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
    sliver: SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final task = entries[index];
        final at = task.completedAt;
        final first =
            index == 0 ||
            !DateUtils.isSameDay(entries[index - 1].completedAt, at);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (first) _heading(at, index == 0),
            Dismissible(
              key: ObjectKey(task),
              direction: DismissDirection.endToStart,
              onDismissed: (_) => onTrash(task),
              background: Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              child: InkWell(
                onTap: () => onEdit(task),
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          at == null
                              ? '– –'
                              : '${two(at.hour)}:${two(at.minute)}',
                          semanticsLabel:
                              at == null
                                  ? '时间未记录'
                                  : '${at.hour}时${at.minute}分完成',
                          style: const TextStyle(
                            fontFamily: PanelStyle.hudFont,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                            color: PanelStyle.muted,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '重新开启任务',
                      onPressed: () => onReopen(task),
                      icon: const Icon(
                        Icons.check_rounded,
                        size: 21,
                        color: PanelStyle.mint,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: PanelStyle.titleFont,
                          fontSize: 18,
                          height: 1.25,
                          color: PanelStyle.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _heading(DateTime? at, bool first) {
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final title =
        at == null
            ? '时间未记录'
            : DateUtils.isSameDay(at, today)
            ? '今天'
            : DateUtils.isSameDay(at, yesterday)
            ? '昨天'
            : '周${'一二三四五六日'[at.weekday - 1]}';
    return Semantics(
      header: true,
      child: Padding(
        padding: EdgeInsets.only(top: first ? 2 : 14, bottom: 2),
        child: Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: PanelStyle.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Expanded(
              child: Divider(
                indent: 12,
                endIndent: 12,
                color: PanelStyle.border,
              ),
            ),
            if (at != null)
              Text(
                '${at.year == today.year ? '' : '${at.year}.'}${two(at.month)}.${two(at.day)}',
                style: const TextStyle(
                  fontFamily: PanelStyle.hudFont,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: PanelStyle.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
