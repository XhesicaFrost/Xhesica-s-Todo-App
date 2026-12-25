import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/deadline.dart';
import 'package:todolist/models/repeat_schedule.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/pages/home_page.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/task_card.dart';

void main() {
  final daily = RepeatSchedule(hour: 8, minute: 30);
  final weekly = RepeatSchedule(
    hour: 19,
    minute: 15,
    weekdays: {DateTime.monday, DateTime.wednesday},
  );
  Todo repeating(RepeatSchedule rule, DateTime due) => Todo(
    title: '跑步',
    description: '训练',
    dateTime: due,
    createdAt: DateTime(2026, 1, 1),
    repeat: rule,
  );

  test('a new rule starts strictly in the future in local time', () {
    expect(
      daily.firstAfter(DateTime(2026, 12, 31, 8, 29)),
      DateTime(2026, 12, 31, 8, 30),
    );
    expect(
      daily.firstAfter(DateTime(2026, 12, 31, 8, 30)),
      DateTime(2027, 1, 1, 8, 30),
    );
    expect(
      weekly.firstAfter(DateTime(2026, 12, 28, 20)),
      DateTime(2026, 12, 30, 19, 15),
    );
    expect(
      weekly.firstAfter(DateTime(2026, 12, 31)),
      DateTime(2027, 1, 4, 19, 15),
    );
  });

  test(
    'daily tasks reset after midnight, not at the deadline, and skip missed dates',
    () {
      for (final completed in [false, true]) {
        final todo = repeating(daily, DateTime(2026, 12, 31, 8, 30))
          ..isDone = completed;
        expect(todo.refreshRepeat(DateTime(2026, 12, 31, 23, 59)), isFalse);
        expect(todo.isDone, completed);
        expect(todo.refreshRepeat(DateTime(2027, 1, 1)), isTrue);
        expect(todo.isDone, isFalse);
        expect(todo.dateTime, DateTime(2027, 1, 1, 8, 30));
        expect(Deadline(todo, DateTime(2027, 1, 1, 4, 15)).remaining, .5);
        expect(todo.refreshRepeat(DateTime(2027, 4, 1, 12)), isTrue);
        expect(todo.dateTime, DateTime(2027, 4, 1, 8, 30));
        expect(todo.refreshRepeat(DateTime(2027, 4, 1, 15)), isFalse);
      }
    },
  );

  test('weekly weekdays and cycle data survive storage, trash and restore', () {
    final original = repeating(weekly, DateTime(2026, 12, 28, 19, 15))
      ..isDone = true;
    final todo = Todo.fromJson(jsonDecode(jsonEncode(original)));
    expect(todo.repeat!.sameAs(weekly), isTrue);
    expect(todo.refreshRepeat(DateTime(2026, 12, 29)), isTrue);
    expect(todo.dateTime, DateTime(2026, 12, 30, 19, 15));
    expect(todo.cycleStartedAt, DateTime(2026, 12, 29));
    final restored = Todo.fromJson(jsonDecode(jsonEncode(todo)));
    expect(restored.cycleStartedAt, todo.cycleStartedAt);
    restored.deletedAt = DateTime(2026, 12, 30);
    expect(restored.refreshRepeat(DateTime(2027, 1, 1)), isFalse);
    restored.deletedAt = null;
    expect(restored.refreshRepeat(DateTime(2027, 1, 1)), isTrue);
    expect(restored.dateTime, DateTime(2027, 1, 4, 19, 15));
    expect(restored.cycleStartedAt, DateTime(2026, 12, 31));
    final legacy = Todo.fromJson(original.toJson()..remove('repeat'));
    expect(legacy.repeat, isNull);
    expect(legacy.refreshRepeat(DateTime(2030)), isFalse);
    expect(legacy.isDone, isTrue);
  });

  test(
    'timeline previews tomorrow once, without duplicating or reopening today',
    () {
      final task = repeating(daily, DateTime(2026, 12, 22, 8, 30));
      final now = DateTime(2026, 12, 22, 10);
      final late = DeadlineOverview([task], now);
      expect(late.overdue, [task]);
      expect(late.events.single.dateTime, DateTime(2026, 12, 23, 8, 30));
      task.isDone = true;
      final completed = DeadlineOverview([], now, completed: [task]);
      expect(completed.next, isNull);
      expect(completed.events.single.todo, same(task));
      expect(task.isDone, isTrue);
      expect(task.dateTime, DateTime(2026, 12, 22, 8, 30));
      final nextDay = DateTime(2026, 12, 23);
      task.refreshRepeat(nextDay);
      expect(
        DeadlineOverview([task], nextDay).events.single.dateTime,
        completed.events.single.dateTime,
      );
    },
  );

  testWidgets(
    'midnight and resume refresh exactly one record and save only when needed',
    (tester) async {
      var now = DateTime(2026, 12, 31, 23, 59, 55);
      final task = repeating(daily, DateTime(2026, 12, 31, 8, 30))
        ..toggleDone(now);
      final todos = [task];
      int saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MyHomePage(
            fetchQuote: () async => null,
            title: '任务面板',
            clock: () => now,
            load: () async => todos,
            save: (_) async {
              saves++;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('已完成 1'), findsOneWidget);
      now = DateTime(2027, 1, 1);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('进行中 1'), findsOneWidget);
      expect(tester.widget<TaskCard>(find.byType(TaskCard)).todo, same(task));
      expect(
        tester
            .widget<DeadlinePanel>(find.byType(DeadlinePanel))
            .overview
            .next!
            .todo,
        task,
      );
      expect(saves, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = DateTime(2027, 2, 12, 6);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(task.dateTime, DateTime(2027, 2, 12, 8, 30));
      expect(todos.length, 2);
      final previous = todos.singleWhere((t) => t.isDone);
      expect(previous.repeat, isNull);
      expect(previous.completedAt, DateTime(2026, 12, 31, 23, 59, 55));
      expect(find.text('已完成 0'), findsOneWidget);
      expect(saves, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'create a weekly task, edit it to daily and then turn off recurrence',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      final todos = <Todo>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MyHomePage(
            fetchQuote: () async => null,
            title: '任务面板',
            load: () async => todos,
            save: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        await tester.ensureVisible(find.text(text));
        await tester.pumpAndSettle();
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      Future<void> open() async {
        await tester.tap(find.byType(TaskCard));
        await tester.pumpAndSettle();
      }

      await tap('新任务');
      await tester.enterText(find.byType(TextFormField), '晨练');
      await tap('重复任务');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '每天'))
            .selected,
        isTrue,
      );
      await tap('每周');
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '每天'))
            .selected,
        isFalse,
      );
      final day = DateTime.now().weekday;
      await tap('周${'一二三四五六日'[day - 1]}');
      expect(find.text('请至少选择一天'), findsOneWidget);
      await tap('周一');
      await tap('周五');
      await tap('执行时间');
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(TimePickerDialog),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), '20');
      await tester.enterText(fields.at(1), '30');
      await tap('OK');
      expect(find.text('20:30'), findsOneWidget);
      await tap('创建任务');
      expect(todos.single.repeat!.hour, 20);
      expect(todos.single.repeat!.minute, 30);
      expect(todos.single.repeat!.weekdays, {1, 5});
      await open();
      await tap('每天');
      await tap('保存修改');
      expect(todos.single.repeat!.daily, isTrue);
      final due = todos.single.dateTime;
      await open();
      await tap('普通任务');
      await tap('保存修改');
      expect(todos.single.repeat, isNull);
      expect(todos.single.dateTime, due);
      expect(tester.takeException(), isNull);
    },
  );
}
