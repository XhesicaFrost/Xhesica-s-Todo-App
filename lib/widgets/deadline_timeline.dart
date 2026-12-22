import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';

/// Real deadlines and previews of upcoming repeat cycles in (now, now + 24h].
class DeadlineTimeline extends StatelessWidget {
  const DeadlineTimeline({
    super.key,
    required this.now,
    required this.events,
    required this.onEdit,
  });

  final DateTime now;
  final List<TimelineEvent> events;
  final ValueChanged<Todo> onEdit;

  Future<void> _openAgenda(BuildContext context) async {
    final choice = await showModalBottomSheet<Todo>(
      context: context,
      showDragHandle: true,
      backgroundColor: PanelStyle.surface,
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '未来 24 小时',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: events.length,
                    itemBuilder: (context, i) {
                      final event = events[i];
                      final task = event.todo;
                      return ListTile(
                        title: Text(task.title),
                        subtitle: Text(
                          event.dateTime != task.dateTime
                              ? '下次 · ${dueLabel(event.dateTime, now)}'
                              : dueLabel(event.dateTime, now),
                          style: TextStyle(
                            color: PanelStyle.deadlineColor(
                              event.dateTime.difference(now),
                            ),
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.pop(context, task),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
    );
    if (context.mounted && choice != null) onEdit(choice);
  }

  @override
  Widget build(BuildContext context) {
    final positions = <double>[];
    final colors = <Color>[];
    for (final event in events) {
      final left = event.dateTime.difference(now);
      positions.add(left.inMicroseconds / Duration.microsecondsPerDay);
      colors.add(PanelStyle.deadlineColor(left));
    }
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final capacity = (width / (96 * scale)).floor().clamp(1, 4);
        final groups = _groups(events, capacity, width);
        final slot = math.min(
          width / math.max(groups.length, 1),
          110.0 * scale,
        );
        final centers = <double>[];
        for (final (i, group) in groups.indexed) {
          // Move labels, never the deadline markers. Reserve enough space for
          // every remaining label, including a task right at the 24-hour edge.
          final target =
              (positions[group.start] + positions[group.end - 1]) / 2 * width;
          final left = centers.isEmpty ? slot / 2 : centers.last + slot;
          final right = width - (groups.length - i - .5) * slot;
          centers.add(target.clamp(left, math.max(left, right)));
        }
        return Semantics(
          button: events.isNotEmpty,
          label: events.isEmpty ? null : '查看未来 24 小时日程',
          child: InkWell(
            onTap: events.isEmpty ? null : () => _openAgenda(context),
            borderRadius: BorderRadius.circular(10),
            child: Column(
              children: [
                if (events.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      '未来 24 小时内没有到期任务',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: PanelStyle.muted),
                    ),
                  )
                else
                  SizedBox(
                    height: 53 * scale,
                    child: Stack(
                      children: [
                        for (final (i, group) in groups.indexed)
                          Positioned(
                            left: centers[i] - slot / 2,
                            width: slot,
                            bottom: 0,
                            child: _label(
                              events[group.start],
                              group.end - group.start,
                              colors[group.start],
                            ),
                          ),
                      ],
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: CustomPaint(
                    painter: _TimelinePainter(
                      positions,
                      groups,
                      centers,
                      colors,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final h in [
                      0,
                      if (width >= 230 * scale) 6,
                      12,
                      if (width >= 230 * scale) 18,
                      24,
                    ])
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            h == 0 ? '现在' : '+${h}h',
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  h == 0 ? PanelStyle.mint : PanelStyle.muted,
                              fontFamily: PanelStyle.hudFont,
                              fontFeatures: PanelStyle.digits,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _label(TimelineEvent event, int count, Color color) {
    final due = event.dateTime;
    final task = event.todo;
    final day = DateUtils.isSameDay(now, due) ? '' : '明天 ';
    final time = '${two(due.hour)}:${two(due.minute)}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$day$time${count > 1 ? '  +${count - 1}' : ''}',
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontFamily: PanelStyle.hudFont,
                fontFeatures: PanelStyle.digits,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            task.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: PanelStyle.text),
          ),
        ],
      ),
    );
  }

  // Split at the widest gaps first. Group markers less than 8 pixels
  // apart and compare absolute times so a clock tick never changes ties.
  static List<({int start, int end})> _groups(
    List<TimelineEvent> events,
    int capacity,
    double width,
  ) {
    if (events.isEmpty) return [];
    final groups = [(start: 0, end: events.length)];
    while (groups.length < capacity) {
      var widest =
          (Duration.microsecondsPerDay * 8 / math.max(width, 1)).floor();
      int? split;
      for (final group in groups) {
        for (var i = group.start + 1; i < group.end; i++) {
          final gap =
              events[i].dateTime
                  .difference(events[i - 1].dateTime)
                  .inMicroseconds;
          if (gap > widest) {
            widest = gap;
            split = i;
          }
        }
      }
      if (split == null) break;
      final boundary = split;
      final index = groups.indexWhere((g) => g.end > boundary);
      final old = groups[index];
      groups[index] = (start: old.start, end: boundary);
      groups.insert(index + 1, (start: boundary, end: old.end));
    }
    return groups;
  }
}

class _TimelinePainter extends CustomPainter {
  const _TimelinePainter(
    this.positions,
    this.groups,
    this.centers,
    this.colors,
  );
  final List<Color> colors;
  final List<double> positions;
  final List<({int start, int end})> groups;
  final List<double> centers;

  @override
  void paint(Canvas canvas, Size size) {
    const y = 26.0;
    final width = size.width;
    final paint =
        Paint()
          ..strokeWidth = 1.2
          ..color = const Color(0xff536173);
    canvas.drawLine(const Offset(0, y), Offset(width, y), paint);
    for (var hour = 0; hour <= 24; hour++) {
      final x = width * hour / 24;
      final major = hour % 6 == 0;
      canvas.drawLine(Offset(x, y), Offset(x, y + (major ? 8 : 4)), paint);
    }
    paint.color = PanelStyle.mint;
    canvas.drawLine(
      const Offset(0, y - 6),
      const Offset(0, y + 8),
      paint..strokeWidth = 2,
    );
    paint.strokeWidth = 1;
    for (final (i, group) in groups.indexed) {
      paint.color = colors[group.start].withValues(alpha: .6);
      final first = positions[group.start] * width;
      final last = positions[group.end - 1] * width;
      canvas.drawLine(Offset(centers[i], 2), Offset(first, y), paint);
      if (last - first > 5) {
        canvas.drawLine(Offset(centers[i], 2), Offset(last, y), paint);
      }
    }
    for (final (i, x) in positions.indexed) {
      canvas.drawCircle(Offset(width * x, y), 3.6, paint..color = colors[i]);
    }
  }

  @override
  bool shouldRepaint(_TimelinePainter oldDelegate) => true;
}
