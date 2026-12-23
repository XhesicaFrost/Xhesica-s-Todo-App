import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/deadline.dart';
import 'package:todolist/models/task_order.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/pages/home_page.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/hourglass.dart';
import 'package:todolist/widgets/panel_style.dart';
import 'package:todolist/widgets/task_card.dart';
import 'package:todolist/widgets/tracking_dial.dart';

void main() {
  final now = DateTime(2026, 12, 22, 20, 30);
  Todo task(String name, int minutes) => Todo(
    title: name,
    description: '',
    dateTime: now.add(Duration(minutes: minutes)),
    createdAt: now.subtract(const Duration(hours: 4)),
  );

  test('hourglass uses visible area, clamped at both ends', () {
    for (final fraction in [-1.0, 0.0, .1, .25, .5, .75, 1.0, 1.2]) {
      final h = Hourglass.fillHeight(fraction);
      expect(h * h, closeTo(fraction.clamp(0, 1), 1e-9));
      expect((1 - h) * (1 + h), closeTo(1 - fraction.clamp(0, 1), 1e-9));
    }
  });

  test(
    'filtered reordering keeps hidden slots and legacy tasks are unpinned',
    () {
      final a = task('a', 10),
          hidden = task('b', 20),
          c = task('c', 30),
          d = task('d', 40);
      final all = [a, hidden, c, d];
      final legacy = Todo.fromJson(a.toJson());
      expect(legacy.pinned, isFalse);
      expect(legacy.manualOrder, isNull);
      expect(TaskOrder.move(all, [a, c, d], d, a), isTrue);
      expect(all..sort(TaskOrder.manual.compare), [d, hidden, a, c]);
      expect(TaskOrder.move(all, [a, c], hidden, c), isFalse);
      expect(DeadlineOverview(all, now).events.map((e) => e.todo), [
        a,
        hidden,
        c,
        d,
      ]);
    },
  );

  Future<void> open(
    WidgetTester tester,
    List<Todo> items, {
    Size size = const Size(390, 950),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          key: UniqueKey(),
          title: '任务面板',
          clock: () => now,
          fetchQuote: () async => '一言',
          load: () async => items,
          save: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<Todo> restore(List<Todo> items) =>
      (jsonDecode(jsonEncode(items)) as List)
          .map((e) => Todo.fromJson(e))
          .toList();
  DeadlineOverview overview(WidgetTester tester) =>
      tester.widget<DeadlinePanel>(find.byType(DeadlinePanel)).overview;
  Finder card(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(TaskCard));
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> drag(WidgetTester tester, String from, String to) async {
    final start = tester.getCenter(card(from));
    final end = tester.getCenter(card(to));
    final touch = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.drag_indicator), findsOneWidget);
    await touch.moveTo(end);
    await tester.pump(const Duration(milliseconds: 1000));
    await touch.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'hold and move in grid and list across a clock tick; restore order',
    (tester) async {
      final items = [task('A', 20), task('B', 70), task('C', 210)];
      await open(tester, items);
      List<String> visible() =>
          tester
              .widgetList<TaskCard>(find.byType(TaskCard))
              .map((c) => c.todo.title)
              .toList();
      expect(visible(), ['A', 'B', 'C']);
      await drag(tester, 'B', 'A');
      expect(visible(), ['B', 'A', 'C']);
      expect(overview(tester).tracked!.todo, items.first);
      await open(tester, restore(items));
      expect(visible(), ['B', 'A', 'C']);
      await tap(tester, find.byTooltip('切换到列表'));
      await drag(tester, 'B', 'A');
      expect(visible(), ['A', 'B', 'C']);
      await tap(tester, find.byTooltip('排序方式'));
      await tap(tester, find.text('截止时间'));
      expect(visible(), ['A', 'B', 'C']);
    },
  );

  testWidgets(
    'pinning survives editing, sorting and restart; completion resumes auto tracking',
    (tester) async {
      var items = [task('交稿', 20), task('写作', 270), task('旅行', 4000)];
      await open(tester, items);
      expect(overview(tester).tracked!.todo, items.first);
      await tap(tester, find.text('切换'));
      await tap(tester, find.widgetWithText(ListTile, '写作'));
      expect(overview(tester).tracked!.todo, items[1]);
      expect(find.text('4h 30m'), findsOneWidget);
      expect(find.text('明天 01:00'), findsWidgets);
      await drag(tester, '写作', '交稿');
      await tap(
        tester,
        find.descendant(
          of: find.byType(TrackingDial),
          matching: find.text('写作'),
        ),
      );
      await tester.enterText(find.byType(TextFormField).first, '修订文稿');
      await tap(tester, find.text('保存修改'));
      items = restore(items);
      await open(tester, items);
      expect(overview(tester).tracked!.todo.title, '修订文稿');
      expect(
        tester.widget<TaskCard>(find.byType(TaskCard).first).todo.title,
        '修订文稿',
      );
      await tap(
        tester,
        find.descendant(of: card('修订文稿'), matching: find.byTooltip('完成任务')),
      );
      expect(items.any((t) => t.pinned), isFalse);
      expect(overview(tester).tracked!.todo, items.first);
      expect(find.text('20m 00s'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'pinned late and distant tasks, return to auto and swipe to delete',
    (tester) async {
      final late = task('昨日', -90)..pinned = true;
      final far = task('旅行', 3060);
      final next = task('明天', 300);
      await open(tester, [late, far, next], size: const Size(320, 900));
      expect(find.text('1h 30m'), findsOneWidget);
      expect(overview(tester).tracked!.overdue, isTrue);
      await tap(tester, find.text('切换'));
      await tap(tester, find.widgetWithText(ListTile, '旅行'));
      expect(find.text('2d 3h'), findsOneWidget);
      await tap(tester, find.text('切换'));
      await tap(tester, find.widgetWithText(ListTile, '自动追踪'));
      expect(overview(tester).tracked!.todo, next);
      await tap(tester, find.text('切换'));
      await tap(tester, find.widgetWithText(ListTile, '昨日'));
      await tester.drag(card('昨日'), const Offset(-280, 0));
      await tester.pumpAndSettle();
      expect(late.isDeleted, isTrue);
      expect(late.pinned, isFalse);
      expect(overview(tester).tracked!.todo, next);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('dragging at the edge scrolls to an initially offscreen card', (
    tester,
  ) async {
    final tasks = List.generate(32, (i) => task('任务 $i', 60 + i * 30));
    await open(tester, tasks);
    final gesture = await tester.startGesture(tester.getCenter(card('任务 0')));
    await tester.pump(const Duration(milliseconds: 550));
    final scrollBottom =
        tester.getBottomLeft(find.byType(CustomScrollView).first).dy;
    await gesture.moveTo(Offset(111, scrollBottom - 5));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    final target = card('任务 10');
    expect(target, findsOneWidget);
    final center = tester.getCenter(target);
    expect(center.dy, inInclusiveRange(0, scrollBottom));
    await gesture.moveTo(center);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tasks.first.manualOrder, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'multi-day dials keep a full ring and highlight only the extra hours',
    (tester) async {
      final face = find.descendant(
        of: find.byType(TrackingDial),
        matching: find.widgetWithText(CustomPaint, '还剩'),
      );
      for (final hours in [54, 48, 24, 6]) {
        final todo = task('交稿', hours * 60)..pinned = hours == 48;
        await open(tester, [todo]);
        final accent = PanelStyle.deadlineColor(Duration(hours: hours));
        final ring =
            hours > 24
                ? Color.lerp(PanelStyle.track, accent, .52)!
                : PanelStyle.track;
        expect(face, paints..circle(color: ring, style: PaintingStyle.stroke));
        if (hours == 48) {
          expect(face, paintsExactlyCountTimes(#drawArc, 0));
        } else {
          expect(
            face,
            paints..arc(
              color: accent,
              sweepAngle: hours == 24 ? 2 * math.pi : math.pi / 2,
            ),
          );
        }
        expect(
          face,
          paints
            ..rrect(color: accent)
            ..circle(color: PanelStyle.mint),
        );
      }
    },
  );

  testWidgets('dial and hourglass cover the last second and 24-hour boundary', (
    tester,
  ) async {
    final first = task('临近截止', 1)
      ..dateTime = now.add(const Duration(milliseconds: 40));
    final tomorrow = task('整天', 1440);
    await open(tester, [first, tomorrow]);
    expect(find.text('0m 01s'), findsOneWidget);
    expect(find.byType(Hourglass), findsNWidgets(2));
    await tap(tester, find.text('切换'));
    await tap(tester, find.widgetWithText(ListTile, '整天'));
    expect(find.text('1d 0h'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
