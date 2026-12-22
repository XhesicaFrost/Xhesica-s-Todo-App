import 'todo.dart';

String two(int value) => value.toString().padLeft(2, '0');

String dueLabel(DateTime due, DateTime now) {
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  bool sameDay(DateTime day) =>
      day.year == due.year && day.month == due.month && day.day == due.day;
  final date =
      sameDay(now)
          ? '今天'
          : sameDay(tomorrow)
          ? '明天'
          : '${due.year == now.year ? '' : '${due.year}年'}${due.month}月${due.day}日';
  return '$date ${two(due.hour)}:${two(due.minute)}';
}

/// A snapshot shared by the countdown, status and remaining-time bar.
class Deadline {
  Deadline(this.todo, DateTime now) : left = todo.dateTime.difference(now);

  final Todo todo;
  final Duration left;

  bool get overdue => !todo.isDone && left <= Duration.zero;

  double get remaining {
    final total =
        todo.dateTime
            .difference(todo.cycleStartedAt ?? todo.createdAt)
            .inMicroseconds;
    if (total <= 0 || todo.isDone || overdue) return 0;
    return (left.inMicroseconds / total).clamp(0.0, 1.0);
  }

  String get percent {
    final value = remaining * 100;
    if (value > 0 && value < 1) return '<1%';
    return '${value.floor()}%';
  }

  Duration get displayDuration {
    // Round future durations up so zero always means the deadline has passed.
    final seconds =
        overdue
            ? left.abs().inSeconds
            : (left.inMicroseconds + 999999) ~/ 1000000;
    return Duration(seconds: seconds);
  }

  String get time {
    if (todo.isDone) return '已完成';
    final duration = displayDuration;
    if (duration.inDays > 0) {
      if (duration.inHours % 24 == 0) return '${duration.inDays} 天';
      return '${duration.inDays} 天 ${duration.inHours % 24} 小时';
    }
    return '${two(duration.inHours)}:${two(duration.inMinutes % 60)}:${two(duration.inSeconds % 60)}';
  }

  String get label => todo.isDone ? time : '${overdue ? '已逾期' : '剩余'} $time';
}

enum Horizon {
  late('已逾期'),
  day('24 小时内'),
  week('1–7 天'),
  later('超过 7 天');

  const Horizon(this.label);
  final String label;

  static Horizon of(Duration left) {
    if (left <= Duration.zero) return late;
    if (left <= const Duration(days: 1)) return day;
    if (left <= const Duration(days: 7)) return week;
    return later;
  }
}

/// A timeline entry can preview tomorrow without creating a second task.
typedef TimelineEvent = ({Todo todo, DateTime dateTime});

/// Global overview, independent of the current grid filter and sort order.
class DeadlineOverview {
  DeadlineOverview(
    List<Todo> active,
    DateTime now, {
    Iterable<Todo> completed = const [],
  }) {
    for (final todo in active) {
      final deadline = Deadline(todo, now);
      if (todo.pinned) pinned = deadline;
      final horizon = Horizon.of(deadline.left);
      buckets[horizon]!.add(todo);
      if (horizon == Horizon.day) {
        events.add((todo: todo, dateTime: todo.dateTime));
      }
      if (!deadline.overdue && (next == null || deadline.left < next!.left)) {
        next = deadline;
      }
    }
    // The grid tracks the current cycle until midnight. After its scheduled
    // time, the following cycle may already fall within the next 24 hours.
    for (final todo in buckets[Horizon.late]!.followedBy(completed)) {
      final schedule = todo.repeat;
      if (schedule == null || todo.isDeleted || todo.dateTime.isAfter(now)) {
        continue;
      }
      final due = schedule.firstAfter(now);
      if (Horizon.of(due.difference(now)) == Horizon.day) {
        events.add((todo: todo, dateTime: due));
      }
    }
    events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  final events = <TimelineEvent>[];
  final buckets = {for (final horizon in Horizon.values) horizon: <Todo>[]};
  Deadline? next;
  Deadline? pinned;
  Deadline? get tracked => pinned ?? next;
}
