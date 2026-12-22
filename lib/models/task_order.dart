import 'todo.dart';

enum TaskOrder {
  deadline('截止时间'),
  priority('优先级'),
  manual('手动排序');

  const TaskOrder(this.title);
  final String title;

  int compare(Todo a, Todo b) {
    if (this == manual) {
      final rank = (a.manualOrder ?? double.infinity).compareTo(
        b.manualOrder ?? double.infinity,
      );
      if (rank != 0) return rank;
    }
    if (this == priority) {
      final rank = a.priority.index.compareTo(b.priority.index);
      if (rank != 0) return rank;
    }
    return a.dateTime.compareTo(b.dateTime);
  }

  /// Start from the visible order, even if it was automatic. Unrelated
  /// tasks (e.g. hidden by a filter) keep their slots in the manual order.
  static bool move(
    List<Todo> all,
    List<Todo> visible,
    Todo source,
    Todo target,
  ) {
    final from = visible.indexOf(source);
    final to = visible.indexOf(target);
    if (from < 0 || to < 0 || from == to) return false;
    final moved = [...visible]..removeAt(from);
    moved.insert(to, source);
    final slots = visible.toSet();
    final ordered = [...all]..sort(manual.compare);
    var cursor = 0;
    for (var i = 0; i < ordered.length; i++) {
      final todo = ordered[i];
      (slots.contains(todo) ? moved[cursor++] : todo).manualOrder = i;
    }
    return true;
  }
}
