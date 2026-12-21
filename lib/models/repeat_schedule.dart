import 'package:flutter/foundation.dart';

/// Local wall-clock time. Empty weekdays means every day, otherwise Monday = 1.
class RepeatSchedule {
  RepeatSchedule({
    required this.hour,
    required this.minute,
    Set<int> weekdays = const {},
  }) : weekdays = Set.unmodifiable(weekdays) {
    if (hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59 ||
        weekdays.any((day) => day < 1 || day > 7)) {
      throw const FormatException('Invalid repeat schedule');
    }
  }

  final int hour;
  final int minute;
  final Set<int> weekdays;

  bool get daily => weekdays.isEmpty;
  String get frequency => daily ? '每天' : '每周';
  bool _matches(DateTime date) => daily || weekdays.contains(date.weekday);

  /// New schedules start in the future. Existing ones remain actionable
  /// through their due day, even after the scheduled time has passed.
  DateTime firstAfter(DateTime now) {
    final today = onOrAfterDay(now);
    return today.isAfter(now)
        ? today
        : onOrAfterDay(DateTime(now.year, now.month, now.day + 1));
  }

  DateTime onOrAfterDay(DateTime date) {
    for (var offset = 0; offset < 7; offset++) {
      final due = DateTime(
        date.year,
        date.month,
        date.day + offset,
        hour,
        minute,
      );
      if (_matches(due)) return due;
    }
    throw StateError('No scheduled day');
  }

  /// A new cycle starts at local midnight after the previous scheduled day.
  DateTime cycleStart(DateTime due) {
    for (var back = 1; back <= 7; back++) {
      final previous = DateTime(due.year, due.month, due.day - back);
      if (_matches(previous)) {
        return DateTime(due.year, due.month, due.day - back + 1);
      }
    }
    throw StateError('No previous scheduled day');
  }

  bool sameAs(RepeatSchedule? other) =>
      other != null &&
      hour == other.hour &&
      minute == other.minute &&
      setEquals(weekdays, other.weekdays);

  Map<String, dynamic> toJson() => {
    'hour': hour,
    'minute': minute,
    'weekdays': weekdays.toList()..sort(),
  };

  factory RepeatSchedule.fromJson(Map<String, dynamic> json) => RepeatSchedule(
    hour: json['hour'],
    minute: json['minute'],
    weekdays: Set<int>.from(json['weekdays'] as List),
  );
}
