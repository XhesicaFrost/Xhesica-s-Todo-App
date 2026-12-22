import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todolist/models/deadline.dart';
import 'package:todolist/models/repeat_schedule.dart';
import 'package:todolist/models/todo.dart';
import 'package:todolist/widgets/deadline_panel.dart';
import 'package:todolist/widgets/deadline_timeline.dart';
import 'package:todolist/widgets/hourglass.dart';
import 'package:todolist/widgets/panel_style.dart';
import 'package:todolist/widgets/task_card.dart';
import 'package:todolist/widgets/tracking_dial.dart';

void main() {
  final now = DateTime(2026, 12, 22, 9);
  Todo task() => Todo(
    title: '交稿',
    description: '',
    createdAt: now.subtract(const Duration(hours: 1)),
    dateTime: now.add(const Duration(hours: 1)),
  );

  test('time colors are continuous, readable, and clamp at the endpoints', () {
    const color = PanelStyle.deadlineColor;
    expect(color(const Duration(days: 30)), color(const Duration(days: 7)));
    expect(color(const Duration(hours: -5)), color(Duration.zero));
    expect(color(const Duration(hours: 12)), PanelStyle.mint);
    expect(
      color(const Duration(minutes: 30)),
      Color.lerp(color(Duration.zero), color(const Duration(hours: 1)), .5),
    );
    for (final hour in [0, 1, 6, 12, 24, 168]) {
      final step = Duration(hours: hour);
      const delta = Duration(seconds: 1);
      expect(color(step - delta).toARGB32(), color(step + delta).toARGB32());
    }
    for (var minute = 0; minute <= 24 * 60; minute += 5) {
      final text = color(Duration(minutes: minute));
      final contrast =
          (text.computeLuminance() + .05) /
          (PanelStyle.surface.computeLuminance() + .05);
      expect(contrast, greaterThan(4.5));
    }
  });

  test('only unfinished tasks in their last hour receive a surface tint', () {
    final todo = task();
    Color background(int minute) => PanelStyle.taskSurface(
      Deadline(todo, now.add(Duration(minutes: minute))),
    );
    expect(background(0), PanelStyle.surface);
    expect(background(30).r, greaterThan(background(0).r));
    expect(background(60).r, greaterThan(background(30).r));
    expect(background(180), background(60));
    todo.isDone = true;
    expect(background(180), PanelStyle.surface);
  });

  testWidgets(
    'dial, cards and timeline change together independently of creation time and priority',
    (tester) async {
      final a = task()..priority = Priority.importantUrgent;
      final b = Todo(
        title: '取快递',
        description: '',
        createdAt: now.subtract(const Duration(days: 6)),
        dateTime: a.dateTime,
      );
      for (final elapsed in [0, 30, 55]) {
        final time = now.add(Duration(minutes: elapsed));
        final expected = PanelStyle.deadlineColor(a.dateTime.difference(time));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    DeadlinePanel(
                      overview: DeadlineOverview([a, b], time),
                      now: time,
                      selected: null,
                      onEdit: (_) {},
                      onFilter: (_) {},
                    ),
                    for (final todo in [a, b])
                      TaskCard(
                        todo: todo,
                        now: time,
                        onEdit: () {},
                        onToggle: () {},
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        final glasses = tester.widgetList<Hourglass>(find.byType(Hourglass));
        expect(glasses.map((g) => g.color), [expected, expected]);
        expect(glasses.first.fraction, isNot(glasses.last.fraction));
        final dialTime = find.descendant(
          of: find.byType(TrackingDial),
          matching: find.text('今天 10:00'),
        );
        final eventTime = find.descendant(
          of: find.byType(DeadlineTimeline),
          matching: find.text('10:00  +1'),
        );
        for (final label in [dialTime, eventTime]) {
          expect(tester.widget<Text>(label).style!.color, expected);
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'tomorrow preview uses next execution time, not the overdue cycle',
    (tester) async {
      final task = Todo(
        title: '晨练',
        description: '',
        createdAt: DateTime(2026, 12, 20),
        repeat: RepeatSchedule(hour: 8, minute: 0),
        dateTime: DateTime(2026, 12, 22, 8),
      );
      final overview = DeadlineOverview([task], now);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DeadlineTimeline(
              now: now,
              events: overview.events,
              onEdit: (_) {},
            ),
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.text('明天 08:00')).style!.color,
        PanelStyle.deadlineColor(const Duration(hours: 23)),
      );
    },
  );
}
