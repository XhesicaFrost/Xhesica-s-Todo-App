import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/deadline.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/deadline_timeline.dart';
import 'package:todolist/widgets/tracking_dial.dart';

void main() {
  final start = DateTime(2026, 12, 31, 22, 30);
  Todo event(String name, int minutes) => Todo(
    title: name,
    description: '',
    createdAt: start,
    dateTime: start.add(Duration(minutes: minutes)),
  );

  Future<void> pumpPanel(
    WidgetTester tester,
    DateTime now,
    List<Todo> tasks, {
    ValueChanged<Todo>? onEdit,
    double width = 390,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: width,
              child: DeadlinePanel(
                overview: DeadlineOverview(tasks, now),
                now: now,
                onEdit: onEdit ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the timeline sits directly below the dial on phones', (
    tester,
  ) async {
    for (final tasks in [
      <Todo>[],
      [event('交稿', 30)],
    ]) {
      await pumpPanel(tester, start, tasks);
      final dial = tester.getRect(find.byType(TrackingDial));
      final timeline = tester.getRect(find.byType(DeadlineTimeline));
      expect(timeline.top - dial.bottom, inInclusiveRange(0, 8));
    }
  });

  testWidgets(
    'rolling 24h window spans midnight, includes +24h, excludes expired tasks',
    (tester) async {
      final events = [
        event('再等一分钟', 1441),
        event('正好一天', 1440),
        event('跨年', 90),
        event('现在到期', 0),
        event('今晚', 30),
      ];
      await pumpPanel(tester, start, events);
      expect(find.textContaining('未来 24 小时'), findsNothing);
      expect(find.text('展开统计'), findsNothing);
      expect(find.text('+24h'), findsOneWidget);
      final timeline = find.byType(DeadlineTimeline);
      Finder label(String text) =>
          find.descendant(of: timeline, matching: find.text(text));
      expect(label('现在到期'), findsNothing);
      expect(label('再等一分钟'), findsNothing);
      expect(label('23:00'), findsOneWidget);
      expect(label('明天 00:00'), findsOneWidget);
      expect(label('明天 22:30'), findsOneWidget);
      expect(
        tester.getCenter(label('今晚')).dx,
        lessThan(tester.getCenter(label('跨年')).dx),
      );
      await pumpPanel(tester, start.add(const Duration(minutes: 90)), events);
      expect(label('跨年'), findsNothing);
      expect(
        tester
            .widget<DeadlineTimeline>(timeline)
            .events
            .map((event) => event.todo.title),
        contains('再等一分钟'),
      );
      await pumpPanel(tester, start.add(const Duration(days: 2)), events);
      expect(label('未来 24 小时内没有到期任务'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'crowded markers open a chronological agenda with editable events',
    (tester) async {
      final a = event('阅读', 30);
      final b = event('提交', 30);
      final c = event('开会', 32);
      final d = event('校对', 700);
      Todo? edited;
      await pumpPanel(
        tester,
        start,
        [d, c, a, b],
        width: 264,
        onEdit: (task) => edited = task,
      );
      expect(find.text('23:00  +2'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(DeadlineTimeline),
          matching: find.text('现在'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsNWidgets(4));
      expect(
        tester.getCenter(find.text('提交')).dy,
        lessThan(tester.getCenter(find.text('开会')).dy),
      );
      await tester.tap(find.text('开会'));
      await tester.pumpAndSettle();
      expect(edited, c);
      expect(tester.takeException(), isNull);
    },
  );
}
