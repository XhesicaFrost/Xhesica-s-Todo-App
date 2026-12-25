import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/repeat_schedule.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/pages/home_page.dart';
import 'package:todolist/widgets/completion_log.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/task_card.dart';

void main() {
  final start = DateTime(2026, 12, 22, 14, 30);
  Todo task(String title, {DateTime? at, RepeatSchedule? schedule}) => Todo(
    title: title,
    description: '备注',
    dateTime: start.add(const Duration(hours: 1)),
    createdAt: start.subtract(const Duration(days: 3)),
    isDone: at != null,
    completedAt: at,
    repeat: schedule,
  );

  Future<void> open(
    WidgetTester tester,
    List<Todo> tasks, {
    DateTime Function()? clock,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 940);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          title: '任务面板',
          clock: clock ?? () => start,
          load: () async => tasks,
          fetchQuote: () async => '一言',
          save: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test(
    'repeated completions survive restarts, missed days and reopening one occurrence',
    () {
      for (final days in [
        <int>{},
        {DateTime.tuesday},
      ]) {
        final series = task(
          '复习',
          schedule: RepeatSchedule(hour: 15, minute: 30, weekdays: days),
        );
        final past = <Todo>[];
        series.toggleDone(start);
        final restored = Todo.fromJson(jsonDecode(jsonEncode(series)));
        final next = start.add(const Duration(days: 14));
        expect(restored.refreshRepeat(next, onArchive: past.add), isTrue);
        expect(restored.refreshRepeat(next, onArchive: past.add), isFalse);
        expect(past.single.completedAt, start);
        expect(past.single.repeat, isNull);
        expect(restored.completedAt, isNull);
        restored.title = '复习第二课';
        restored.toggleDone(next);
        restored.refreshRepeat(
          next.add(const Duration(days: 1)),
          onArchive: past.add,
        );
        expect(past.map((t) => t.title), ['复习', '复习第二课']);
        expect(past.last.completedAt, next);
        past.first.toggleDone(next);
        expect(past.first.completedAt, isNull);
        expect(past.last.isDone, isTrue);
        expect(restored.isDone, isFalse);
        expect(restored.repeat, isNotNull);
      }
    },
  );

  testWidgets(
    'history groups actual times, filters by day and preserves tracking',
    (tester) async {
      final tracked = task('当前目标')..pinned = true;
      final legacy = task('旧记录')..isDone = true;
      final today = task('今天晚些', at: start);
      final earlier = task('今天早些', at: DateTime(2026, 12, 22, 8, 15));
      final yesterday = task('昨日提交', at: DateTime(2026, 12, 21, 19, 12));
      final deleted = task('已删除', at: start)..deletedAt = DateTime.now();
      await open(tester, [tracked, legacy, earlier, yesterday, today, deleted]);
      final panel = find.byType(DeadlinePanel);
      final bounds = tester.getRect(panel);
      await tap(tester, find.text('已完成 2'));
      expect(tester.getRect(panel), bounds);
      expect(find.text('时间未记录'), findsOneWidget);
      expect(find.text('已删除'), findsNothing);
      expect(find.text('今天'), findsOneWidget);
      expect(find.text('昨天'), findsOneWidget);
      final log = tester.widget<CompletionLog>(find.byType(CompletionLog));
      expect(log.entries, [today, earlier, yesterday, legacy]);
      expect(find.text('08:15'), findsOneWidget);
      await tap(tester, find.byTooltip('选择完成日期'));
      await tap(tester, find.text('21'));
      await tap(tester, find.text('OK'));
      expect(find.text('昨日提交'), findsOneWidget);
      expect(find.text('今天晚些'), findsNothing);
      expect(find.text('已完成 2'), findsOneWidget);
      expect(
        tester.widget<DeadlinePanel>(panel).overview.tracked!.todo,
        same(tracked),
      );
      await tap(tester, find.byTooltip('显示全部日期'));
      expect(find.text('今天晚些'), findsOneWidget);
      await tap(tester, find.byTooltip('重新开启任务').first);
      expect(today.completedAt, isNull);
      expect(find.text('已完成 1'), findsOneWidget);
    },
  );

  testWidgets(
    'completion saves immediately and count resets at midnight without a repeat',
    (tester) async {
      var now = DateTime(2026, 12, 31, 23, 59, 58);
      final item = task('本年收尾');
      await open(tester, [item], clock: () => now);
      await tester.tap(find.byTooltip('完成任务'));
      await tester.pump();
      expect(item.completedAt, now);
      expect(find.text('已完成 1'), findsOneWidget);
      expect(tester.widget<TaskCard>(find.byType(TaskCard)).finishing, isTrue);
      await tester.pump(TaskCard.finishDuration);
      expect(find.byType(TaskCard), findsNothing);
      await tap(tester, find.text('已完成 1'));
      expect(find.text('今天'), findsOneWidget);
      now = DateTime(2027, 1, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('已完成 0'), findsOneWidget);
      expect(find.text('昨天'), findsOneWidget);
      expect(find.text('2026.12.31'), findsOneWidget);
      expect(find.text('23:59'), findsOneWidget);
    },
  );

  testWidgets(
    'long logs build on demand and swiping then restoring keeps the time',
    (tester) async {
      final items = List.generate(
        240,
        (i) => task('记录 $i', at: start.subtract(Duration(days: i))),
      );
      await open(tester, items);
      await tap(tester, find.text('已完成 1'));
      expect(find.byTooltip('重新开启任务').evaluate().length, lessThan(20));
      await tester.drag(find.text('记录 0'), const Offset(-310, 0));
      await tester.pumpAndSettle();
      expect(items.first.isDeleted, isTrue);
      expect(find.text('已完成 0'), findsOneWidget);
      await tap(tester, find.text('撤销'));
      expect(items.first.completedAt, start);
      expect(find.text('已完成 1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('记录 40'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('记录 40'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('editing a logged task keeps its original completion time', (
    tester,
  ) async {
    final items = [task('改名前', at: start)];
    await open(tester, items);
    await tap(tester, find.text('已完成 1'));
    await tap(tester, find.text('改名前'));
    await tester.enterText(find.byType(TextFormField).first, '改名后');
    await tester.ensureVisible(find.text('保存修改'));
    await tap(tester, find.text('保存修改'));
    expect(items.single.completedAt, start);
    expect(find.text('改名后'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CompletionLog),
        matching: find.text('14:30'),
      ),
      findsOneWidget,
    );
  });
}
