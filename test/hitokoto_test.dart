import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:todolist/pages/home_page.dart';
import 'package:todolist/services/hitokoto_service.dart';

void main() {
  Future<String?> request(MockClientHandler handler) => http.runWithClient(
    HitokotoService.fetchHitokoto,
    () => MockClient(handler),
  );

  test(
    'fetches UTF-8 text from the original endpoint and trims whitespace',
    () async {
      final result = await request((req) async {
        expect(req.url.host, 'v1.hitokoto.cn');
        expect(req.url.queryParameters['encode'], 'text');
        return http.Response.bytes(
          utf8.encode('  一句话。\n'),
          200,
          headers: {'content-type': 'text/plain; charset=utf-8'},
        );
      });
      expect(result, '一句话。');
    },
  );

  test('offline, error pages and empty responses supply no quote', () async {
    expect(
      await request((_) async => throw http.ClientException('offline')),
      isNull,
    );
    expect(
      await request((_) async => http.Response('unavailable', 503)),
      isNull,
    );
    expect(await request((_) async => http.Response('  ', 200)), isNull);
    expect(
      await request(
        (_) async => http.Response(
          '<html>error</html>',
          200,
          headers: {'content-type': 'text/html'},
        ),
      ),
      isNull,
    );
  });

  testWidgets('a stalled request times out silently', (tester) async {
    final result = request((_) => Completer<http.Response>().future);
    await tester.pump(const Duration(seconds: 9));
    expect(await result, isNull);
  });

  Future<void> openBoard(
    WidgetTester tester,
    Future<String?> Function() fetch,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          title: '任务面板',
          load: () async => [],
          save: (_) async {},
          fetchQuote: fetch,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'home fetches once, retries in place, and shares the quote with the dialog',
    (tester) async {
      final pending = Completer<String?>();
      final long = '这是一个很长的句子。' * 12;
      var calls = 0;
      await openBoard(tester, () async {
        calls++;
        return switch (calls) {
          1 => null,
          2 => pending.future,
          3 => null,
          _ => '另一句',
        };
      });
      await tester.pump(const Duration(seconds: 3));
      expect(calls, 1);
      expect(find.text('Time is running out'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      final refresh = find.byTooltip('刷新一言');
      await tester.tap(refresh);
      await tester.pump();
      await tester.tap(refresh);
      expect(calls, 2);
      pending.complete(long);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(long)).maxLines, 2);
      expect(find.text('Time is running out'), findsNothing);
      await tester.tap(refresh);
      await tester.pumpAndSettle();
      expect(calls, 3);
      expect(find.text('Time is running out'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tester.tap(find.text('Time is running out'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        'Time is running out',
      );
      await tester.tap(find.text('换一句'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect(find.text('另一句'), findsOneWidget);
      expect(calls, 4);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a slow quote does not block tasks or update a disposed page', (
    tester,
  ) async {
    final pending = Completer<String?>();
    await openBoard(tester, () => pending.future);
    expect(find.text('新任务'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete('迟到的句子');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
