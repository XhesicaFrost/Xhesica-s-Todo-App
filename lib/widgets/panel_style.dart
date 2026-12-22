import 'package:flutter/material.dart';
import '../models/deadline.dart';

abstract final class PanelStyle {
  static const background = Color(0xff0d1015);
  static const surface = Color(0xff191e26);
  static const border = Color(0xff2b323d);
  static const track = Color(0xff343e4c);
  static const text = Color(0xfff1f4f8);
  static const muted = Color(0xffa3afbf);
  static const mint = Color(0xff66f0c4);
  static const titleFont = 'SmileySans';
  static const hudFont = 'ChakraPetch';
  static const digits = [FontFeature.tabularFigures()];

  // Elapsed time since creation and the user-selected priority do not
  // affect this scale. Two tasks with the same deadline always match.
  static const _stops = [
    (0, Color(0xffff6978)),
    (1, Color(0xffff9652)),
    (6, Color(0xffffd266)),
    (12, mint),
    (24, Color(0xff77d4ff)),
    (168, Color(0xff99b3ff)),
  ];

  static Color deadlineColor(Duration left) {
    final hours = left.inMicroseconds / Duration.microsecondsPerHour;
    if (hours <= 0) return _stops.first.$2;
    for (var i = 1; i < _stops.length; i++) {
      final (end, to) = _stops[i];
      if (hours <= end) {
        final (start, from) = _stops[i - 1];
        return Color.lerp(from, to, (hours - start) / (end - start))!;
      }
    }
    return _stops.last.$2;
  }

  static Color taskSurface(Deadline deadline) {
    if (deadline.todo.isDone || deadline.left >= const Duration(hours: 1)) {
      return surface;
    }
    final strength =
        1 -
        (deadline.left.inMicroseconds / Duration.microsecondsPerHour).clamp(
          0.0,
          1.0,
        );
    return Color.lerp(surface, deadlineColor(deadline.left), .12 * strength)!;
  }
}

extension HorizonStyle on Horizon {
  Color get color => switch (this) {
    Horizon.late => PanelStyle.deadlineColor(Duration.zero),
    Horizon.day => const Color(0xffffb568),
    Horizon.week => PanelStyle.deadlineColor(const Duration(days: 1)),
    Horizon.later => PanelStyle.deadlineColor(const Duration(days: 7)),
  };
}
