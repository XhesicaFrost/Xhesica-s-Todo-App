import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import 'panel_style.dart';
import 'deadline_timeline.dart';
import 'tracking_dial.dart';

class DeadlinePanel extends StatelessWidget {
  const DeadlinePanel({
    super.key,
    required this.overview,
    required this.now,
    required this.onEdit,
    this.onSwitch,
  });

  final DeadlineOverview overview;
  final DateTime now;
  final ValueChanged<Todo> onEdit;
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    final dial = TrackingDial(
      deadline: overview.tracked,
      now: now,
      hasLate: overview.overdue.isNotEmpty,
      onEdit: onEdit,
      onSwitch: onSwitch,
    );
    final timeline = Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
      child: DeadlineTimeline(
        now: now,
        events: overview.events,
        onEdit: onEdit,
      ),
    );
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
                        Expanded(child: timeline),
                      ],
                    )
                    : Column(children: [dial, timeline]),
      ),
    );
  }
}
