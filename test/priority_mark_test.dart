import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/repeat_schedule.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/widgets/panel_style.dart';
import 'package:todolist/widgets/priority_mark.dart';
import 'package:todolist/widgets/task_card.dart';

void main() {
  test('existing priority indices keep their meaning', () {
    expect(Priority.values.map((p) => (p.isImportant, p.isUrgent)), [
      (true, true),
      (true, false),
      (false, true),
      (false, false),
    ]);
  });

  testWidgets('priority stays readable on a narrow card with all flags', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 31, 23, 30);
    final todo = Todo(
      title: '提交课程设计终稿和完整的实验记录',
      description: '',
      createdAt: now.subtract(const Duration(days: 1)),
      dateTime: DateTime(2026, 12, 31, 23, 15),
      color: Colors.purple,
      pinned: true,
      repeat: RepeatSchedule(hour: 23, minute: 15),
    );
    for (final priority in Priority.values) {
      todo.priority = priority;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 139,
              height: 146,
              child: TaskCard(
                todo: todo,
                compact: true,
                now: now,
                onEdit: () {},
                onToggle: () {},
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.widget<Text>(find.text(todo.title)).style?.fontFamily,
        PanelStyle.titleFont,
      );
      expect(find.text('今天 23:15'), findsOneWidget);
      expect(find.text(priority.displayName), findsNothing);
      final mark = find.byType(PriorityMark);
      if (priority == Priority.notImportantNotUrgent) {
        expect(mark, findsNothing);
      } else {
        expect(mark, findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp(priority.displayName)),
          findsOneWidget,
        );
        expect(tester.getSize(mark).height, greaterThanOrEqualTo(16));
      }
    }
  });
}
