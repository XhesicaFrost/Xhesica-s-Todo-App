import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/deadline.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/services/storage_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime(2026, 12, 31, 23);
  final end = start.add(const Duration(hours: 2));
  Todo task() =>
      Todo(title: '测试', description: '', createdAt: start, dateTime: end);

  test('remaining time decreases and clamps at both ends', () {
    final todo = task();
    expect(
      Deadline(todo, start.subtract(const Duration(days: 1))).remaining,
      1,
    );
    final middle = Deadline(todo, start.add(const Duration(hours: 1)));
    expect(middle.remaining, .5);
    expect(middle.time, '01:00:00');
    expect(
      Deadline(todo, end.subtract(const Duration(milliseconds: 10))).time,
      '00:00:01',
    );
    expect(Deadline(todo, end).overdue, isTrue);
    final late = Deadline(todo, end.add(const Duration(seconds: 2)));
    expect(late.remaining, 0);
    expect(late.label, '已逾期 00:00:02');
    expect(Deadline(todo.copyWith(dateTime: start), start).remaining, 0);
    expect(dueLabel(end, start), '明天 01:00');
  });

  test('long deadlines, completed tasks and re-opening', () {
    final todo = task().copyWith(dateTime: end.add(const Duration(days: 90)));
    expect(Deadline(todo, start).time, '90 天 2 小时');
    todo.isDone = true;
    final later = end.add(const Duration(days: 91));
    expect(Deadline(todo, later).overdue, isFalse);
    expect(Deadline(todo, later).time, '已完成');
    todo.isDone = false;
    expect(Deadline(todo, later).overdue, isTrue);
    expect(Todo.fromJson(todo.toJson()).createdAt, start);
  });

  test(
    'legacy file gets one baseline and survives successive writes',
    () async {
      final dir = await Directory.systemTemp.createTemp('quest_test');
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => dir.path);
      addTearDown(() async {
        messenger.setMockMethodCallHandler(channel, null);
        await dir.delete(recursive: true);
      });
      final file = File('${dir.path}/todo_list.json');
      final old = task().toJson()..remove('createdAt');
      await file.writeAsString(jsonEncode([old]));
      final todos = await StorageHelper.loadTodoList();
      final again = await StorageHelper.loadTodoList();
      expect(again.single.createdAt, todos.single.createdAt);
      expect(again.single.dateTime, end);
      final first = StorageHelper.saveTodoList(todos);
      todos.single.toggleDone(start);
      await Future.wait([first, StorageHelper.saveTodoList(todos)]);
      final saved = (await StorageHelper.loadTodoList()).single;
      expect(saved.isDone, isTrue);
      expect(saved.completedAt, start);
      saved.toggleDone(end);
      await StorageHelper.saveTodoList([saved]);
      expect((await StorageHelper.loadTodoList()).single.completedAt, isNull);
    },
  );

  test(
    'timeline rolls forward at 24 hours and moves expired tasks to overdue',
    () {
      final short = task();
      final day = task().copyWith(dateTime: end.add(const Duration(days: 1)));
      final week = task().copyWith(dateTime: end.add(const Duration(days: 7)));
      final active = [week, day, short];
      final before = DeadlineOverview(
        active,
        end.subtract(const Duration(seconds: 1)),
      );
      expect(before.next!.todo, short);
      expect(before.events.map((e) => e.todo), [short]);
      expect(before.overdue, isEmpty);
      final at = DeadlineOverview(active, end);
      expect(at.next!.todo, day);
      expect(at.overdue, [short]);
      expect(at.events.map((e) => e.todo), [day]);
      expect(DeadlineOverview(active, week.dateTime).next, isNull);
      expect(DeadlineOverview([], end).next, isNull);
    },
  );
}
