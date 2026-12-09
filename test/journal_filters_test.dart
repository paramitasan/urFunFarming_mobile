import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_list_screen.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

final listJson = {
  'count': 1,
  'page': 1,
  'num_pages': 1,
  'results': [
    {
      'id': 1,
      'display_name': 'Rosella',
      'garden_name': 'Balcony Pots',
      'planting_date': '2026-09-01',
      'is_public': true,
      'entry_count': 0,
      'latest_entry': null,
    },
  ],
  'counts': {
    'stage': {'flowering': 5},
    'health': {'healthy': 12},
  },
};

/// The journal list on a phone-sized screen with a fake server. Every
/// list request lands in the returned list.
Future<List<http.Request>> openList(WidgetTester tester) async {
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      sent.add(request);
      return reply(listJson);
    }),
    session: const MarketSession('abc', 'Idris', true),
  );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => JournalProvider(JournalApi(api))..loadList(),
      child: const MaterialApp(home: Scaffold(body: JournalListScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return sent;
}

void main() {
  testWidgets('ticking a stage and Apply reloads the list with it',
      (tester) async {
    final sent = await openList(tester);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    // The counts come from the list's answer.
    expect(find.text('5'), findsOneWidget);
    await tester.tap(find.text('Flowering'));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text('Filters'), findsNothing);
    expect(sent.last.url.queryParametersAll['stage'], ['flowering']);
  });

  testWidgets('closing without Apply keeps the list as it was', (tester) async {
    final sent = await openList(tester);

    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flowering'));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(sent, hasLength(1));
    // Opened again, the box is empty like before.
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Flowering, 5')),
      matchesSemantics(isChecked: false, hasCheckedState: true),
    );
  });
}
