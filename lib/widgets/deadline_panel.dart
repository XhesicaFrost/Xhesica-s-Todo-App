import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';
import 'deadline_timeline.dart';

class DeadlinePanel extends StatefulWidget {
  const DeadlinePanel({
    super.key,
    required this.overview,
    required this.now,
    required this.selected,
    required this.onFilter,
    required this.onEdit,
  });

  final DeadlineOverview overview;
  final DateTime now;
  final Horizon? selected;
  final ValueChanged<Horizon?> onFilter;
  final ValueChanged<Todo> onEdit;

  @override
  State<DeadlinePanel> createState() => _DeadlinePanelState();
}

class _DeadlinePanelState extends State<DeadlinePanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final next = widget.overview.next;
    final hasLate = widget.overview.buckets[Horizon.late]!.isNotEmpty;
    final dial = InkWell(
      onTap: next == null ? null : () => widget.onEdit(next.todo),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 16, 12),
        child: LayoutBuilder(
          builder: (context, box) {
            final size = math.min(146.0, box.maxWidth * .43);
            return Row(
              children: [
                SizedBox.square(dimension: size, child: _Gauge(deadline: next)),
                SizedBox(width: box.maxWidth * .05),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            color: PanelStyle.mint,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Text(
                              '下一项截止',
                              style: TextStyle(
                                color: PanelStyle.mint,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (next != null)
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: PanelStyle.muted,
                              size: 17,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          next?.time ?? '--:--:--',
                          style: const TextStyle(
                            fontFeatures: PanelStyle.digits,
                            fontSize: 39,
                            height: 1.16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        next?.todo.title ?? (hasLate ? '仅剩逾期任务' : '暂无待办任务'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        next != null
                            ? dueLabel(next.todo.dateTime, widget.now)
                            : hasLate
                            ? '展开统计可筛选逾期任务'
                            : '添加任务后开始计时',
                        style: const TextStyle(
                          color: PanelStyle.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    final stats = _distribution();
    return Material(
      color: PanelStyle.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: PanelStyle.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder:
            (context, box) =>
                box.maxWidth >= 680
                    ? Row(
                      children: [
                        Expanded(child: dial),
                        const SizedBox(
                          height: 112,
                          child: VerticalDivider(
                            width: 1,
                            color: PanelStyle.track,
                          ),
                        ),
                        Expanded(child: stats),
                      ],
                    )
                    : Column(children: [dial, stats]),
      ),
    );
  }

  Widget _distribution() {
    final counts = widget.overview.buckets;
    final selected = widget.selected;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Divider(height: 1, color: PanelStyle.border),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '未来 24 小时 · ${widget.overview.events.length} 项',
                    style: const TextStyle(
                      color: PanelStyle.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Semantics(
                  expanded: _expanded,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: PanelStyle.muted,
                      minimumSize: const Size(60, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    iconAlignment: IconAlignment.end,
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                    ),
                    label: Text(
                      _expanded ? '收起统计' : '展开统计',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: DeadlineTimeline(
              now: widget.now,
              events: widget.overview.events,
              onEdit: widget.onEdit,
            ),
          ),
          const SizedBox(height: 6),
          if (_expanded)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final h in Horizon.values)
                  Expanded(
                    child: Semantics(
                      selected: h == selected,
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onFilter(selected == h ? null : h),
                        child: Ink(
                          decoration: BoxDecoration(
                            color:
                                selected == h
                                    ? h.color.withValues(alpha: .12)
                                    : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 5,
                            horizontal: 2,
                          ),
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${counts[h]!.length}',
                                  style: TextStyle(
                                    color: h.color,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: PanelStyle.digits,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                h.label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color:
                                      selected == h
                                          ? h.color
                                          : PanelStyle.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.deadline});
  final Deadline? deadline;

  @override
  Widget build(BuildContext context) {
    final value = deadline?.percent ?? '—';
    return Semantics(
      label: '下一项任务剩余时间比例',
      value: value,
      excludeSemantics: true,
      child: CustomPaint(
        painter: _DialPainter(deadline?.remaining),
        child: Center(
          child: FractionallySizedBox(
            widthFactor: .66,
            heightFactor: .54,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 34,
                      height: 1.15,
                      letterSpacing: -.8,
                      fontFeatures: PanelStyle.digits,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '剩余时间',
                    style: TextStyle(fontSize: 13, color: PanelStyle.muted),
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

/// A 270-degree gauge with one tick per 2% and longer marks every 10%.
class _DialPainter extends CustomPainter {
  const _DialPainter(this.value);
  final double? value;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    const start = math.pi * .75;
    const sweep = math.pi * 1.5;
    final track = Rect.fromCircle(center: center, radius: radius * .8);
    final paint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = radius * .103
          ..color = PanelStyle.track;
    canvas.drawArc(track, start, sweep, false, paint);
    if (value != null && value! > 0) {
      paint.color = PanelStyle.mint;
      canvas.drawArc(track, start, sweep * value!, false, paint);
    }
    for (var i = 0; i <= 50; i++) {
      final major = i % 5 == 0;
      final angle = start + sweep * i / 50;
      paint
        ..color =
            value != null && i / 50 <= value!
                ? PanelStyle.mint
                : major
                ? PanelStyle.muted
                : const Color(0xff526070)
        ..strokeWidth = major ? 1.7 : 1;
      canvas.drawLine(
        center + Offset.fromDirection(angle, radius * .90),
        center + Offset.fromDirection(angle, radius * (major ? 1 : .955)),
        paint,
      );
    }
    if (value != null) {
      final tip =
          center +
          Offset.fromDirection(start + sweep * value!, track.width / 2);
      paint
        ..style = PaintingStyle.fill
        ..color = PanelStyle.mint;
      canvas.drawCircle(tip, radius * .081, paint);
      paint.color = PanelStyle.background;
      canvas.drawCircle(tip, radius * .043, paint);
    }
  }

  @override
  bool shouldRepaint(_DialPainter oldDelegate) => value != oldDelegate.value;
}
