import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/pages/home_page.dart';
import 'package:todolist/widgets/task_card.dart';
import 'package:todolist/widgets/priority_mark.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/live_clock.dart';

void main() {
  Future<void> pumpBoard(WidgetTester tester, List<Todo> todos) async {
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
  }

  testWidgets('editing priority updates the tracked task and its card', (
    tester,
  ) async {
    final task = Todo(
      title: '交稿',
      description: '',
      dateTime: DateTime.now().add(const Duration(hours: 1)),
    );
    await pumpBoard(tester, [task]);
    expect(find.byType(PriorityMark), findsNothing);
    await tester.tap(find.text('交稿').first);
    await tester.pumpAndSettle();
    final menu = find.byType(DropdownButtonFormField<Priority>);
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('重要且紧急').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存修改'));
    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();
    final marks = tester.widgetList<PriorityMark>(find.byType(PriorityMark));
    expect(marks.map((m) => m.priority), [
      Priority.importantUrgent,
      Priority.importantUrgent,
    ]);
  });

  testWidgets('create, edit from search, complete and reopen the same task', (
    tester,
  ) async {
    final todos = <Todo>[];
    await pumpBoard(tester, todos);
    await tester.tap(find.text('新任务'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '交稿');
    await tester.tap(find.text('30 分钟'));
    await tester.ensureVisible(find.text('创建任务'));
    await tester.tap(find.text('创建任务'));
    await tester.pumpAndSettle();
    final created = todos.single.createdAt;
    expect(
      todos.single.dateTime.difference(created),
      const Duration(minutes: 30),
    );
    await tester.tap(find.byTooltip('搜索任务'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('交稿'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '交终稿');
    await tester.ensureVisible(find.text('保存修改'));
    await tester.tap(find.text('保存修改'));
    await tester.pumpAndSettle();
    expect(todos.single.createdAt, created);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TaskCard>(find.byType(TaskCard)).todo.title, '交终稿');
    await tester.tap(find.byTooltip('完成任务'));
    await tester.pumpAndSettle();
    expect(todos.single.isDone, isTrue);
    await tester.tap(find.text('已完成 1'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('剩余时间'), findsNothing);
    await tester.tap(find.byTooltip('重新开启任务'));
    await tester.pumpAndSettle();
    expect(todos.single.isDone, isFalse);
  });

  testWidgets('overdue first, narrow layout, swipe and restore', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final future = Todo(
      title: '长期任务',
      description: '',
      dateTime: now.add(const Duration(days: 45)),
    );
    final late = Todo(
      title: '已过期的任务',
      description: '示例备注',
      dateTime: now.subtract(const Duration(minutes: 3)),
    );
    await pumpBoard(tester, [future, late]);
    expect(tester.widget<TaskCard>(find.byType(TaskCard).first).todo, late);
    expect(tester.takeException(), isNull);
    await tester.drag(find.text('已过期的任务'), const Offset(-280, 0));
    await tester.pumpAndSettle();
    expect(late.isDeleted, isTrue);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(late.isDeleted, isFalse);
  });

  testWidgets(
    'one tick per second, pause in background and refresh on resume',
    (tester) async {
      int builds = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LiveClock(
            builder: (_) {
              builds++;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final start = builds;
      await tester.pump(const Duration(seconds: 1));
      expect(builds, start + 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      expect(builds, start + 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(builds, start + 2);
    },
  );

  testWidgets(
    'priority order keeps overdue items above higher priority tasks',
    (tester) async {
      final now = DateTime.now();
      final todos = [
        Todo(
          title: '长期',
          description: '',
          dateTime: now.add(const Duration(days: 25)),
          priority: Priority.importantUrgent,
        ),
        Todo(
          title: '短期',
          description: '',
          dateTime: now.add(const Duration(hours: 1)),
        ),
        Todo(
          title: '逾期',
          description: '',
          dateTime: now.subtract(const Duration(days: 1)),
        ),
      ];
      await pumpBoard(tester, todos);
      List<String> titles() =>
          tester
              .widgetList<TaskCard>(find.byType(TaskCard))
              .map((w) => w.todo.title)
              .toList();
      expect(titles(), ['逾期', '短期', '长期']);
      await tester.tap(find.byTooltip('排序方式'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('优先级'));
      await tester.pumpAndSettle();
      expect(titles(), ['逾期', '长期', '短期']);
    },
  );

  testWidgets(
    'empty names are rejected even when the field is scrolled offscreen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 480);
      addTearDown(tester.view.reset);
      final todos = <Todo>[];
      await pumpBoard(tester, todos);
      await tester.tap(find.text('新任务'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '  ');
      await tester.pumpAndSettle();
      await tester.drag(find.text('截止时间'), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('创建任务'));
      await tester.pumpAndSettle();
      expect(find.text('请输入任务名称'), findsOneWidget);
      expect(todos, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('tablet and landscape cards constrain long titles and dates', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final items = [
      for (int i = 0; i < 4; i++)
        Todo(
          title: '调研周末城市骑行路线和露营计划' * 3,
          description: '备注' * 40,
          dateTime: DateTime(2099, 12, 31),
        ),
    ];
    await pumpBoard(tester, items);
    for (final size in const [
      Size(768, 1024),
      Size(1024, 768),
      Size(640, 320),
      Size(430, 932),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(TaskCard).first).width,
        lessThanOrEqualTo(720),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'panel follows the next deadline across tabs and task completion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      Todo due(String name, int hours) => Todo(
        title: name,
        description: '',
        dateTime: now.add(Duration(hours: hours)),
      );
      final late = due('上周任务', -1);
      final soon = due('短期任务', 2);
      final later = due('远期任务', 240);
      final finished = due('已交付', 1)..toggleDone(now);
      final deleted = due('已删除', 1)..deletedAt = now;
      await pumpBoard(tester, [later, late, soon, finished, deleted]);
      DeadlinePanel panel() =>
          tester.widget<DeadlinePanel>(find.byType(DeadlinePanel));
      expect(panel().overview.next!.todo, soon);
      expect(find.text('进行中 3'), findsOneWidget);
      expect(find.text('已完成 1'), findsOneWidget);
      expect(find.byType(TaskCard), findsNWidgets(3));
      await tester.tap(find.text('已完成 1'));
      await tester.pumpAndSettle();
      expect(find.text(finished.title), findsOneWidget);
      expect(find.byType(TaskCard), findsNothing);
      expect(find.byTooltip('选择完成日期'), findsOneWidget);
      expect(find.byTooltip('排序方式'), findsNothing);
      expect(panel().overview.next!.todo, soon);
      await tester.tap(find.text('进行中 3'));
      await tester.pumpAndSettle();
      final card = find.widgetWithText(TaskCard, soon.title);
      await tester.tap(
        find.descendant(of: card, matching: find.byTooltip('完成任务')),
      );
      await tester.pumpAndSettle();
      expect(panel().overview.next!.todo, later);
      expect(find.byType(TaskCard), findsNWidgets(2));
      await tester.tap(find.byTooltip('切换到列表'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TaskCard>(find.byType(TaskCard).first).compact,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
