import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';
import 'deadline_timeline.dart';
import 'tracking_dial.dart';

class DeadlinePanel extends StatefulWidget {
  const DeadlinePanel({
    super.key,
    required this.overview,
    required this.now,
    required this.selected,
    required this.onFilter,
    required this.onEdit,
    this.onSwitch,
  });

  final DeadlineOverview overview;
  final DateTime now;
  final Horizon? selected;
  final ValueChanged<Horizon?> onFilter;
  final ValueChanged<Todo> onEdit;
  final VoidCallback? onSwitch;

  @override
  State<DeadlinePanel> createState() => _DeadlinePanelState();
}

class _DeadlinePanelState extends State<DeadlinePanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final dial = TrackingDial(
      deadline: widget.overview.tracked,
      now: widget.now,
      hasLate: widget.overview.buckets[Horizon.late]!.isNotEmpty,
      onEdit: widget.onEdit,
      onSwitch: widget.onSwitch,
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
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: dial,
                          ),
                        ),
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
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                const Expanded(
                  child: Divider(
                    height: 1,
                    endIndent: 6,
                    color: PanelStyle.border,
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
                                    fontFamily: PanelStyle.hudFont,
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
