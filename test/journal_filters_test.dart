import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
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
/// list request lands in the returned list. With [noMatches], a list
/// asked for with a stage or health filter comes back empty.
Future<List<http.Request>> openList(
  WidgetTester tester, {
  bool noMatches = false,
}) async {
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      // The Plant menu's list: every plant the grower owns.
      if (request.url.path == '/api/journal/my-plants/') {
        return reply({
          ...listJson,
          'results': [
            ...listJson['results']! as List,
            {
              'id': 2,
              'display_name': 'Thai basil',
              'garden_name': 'Tebet Rooftop Garden',
              'planting_date': '2026-09-01',
              'is_public': false,
            },
          ],
        });
      }
      sent.add(request);
      final filtered = request.url.queryParameters.containsKey('stage') ||
          request.url.queryParameters.containsKey('health');
      if (noMatches && filtered) {
        return reply({...listJson, 'count': 0, 'results': []});
      }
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

/// Turns filters on straight through the provider, like Apply does.
Future<void> setFilters(
  WidgetTester tester, {
  int? plant,
  Set<Stage> stages = const {},
  Set<Health> healths = const {},
  JournalSort sort = JournalSort.recent,
}) async {
  final context = tester.element(find.byType(JournalListScreen));
  context.read<JournalProvider>().applyFilters(
        plant: plant,
        plantName: 'Thai basil',
        stages: stages,
        healths: healths,
        sort: sort,
      );
  await tester.pumpAndSettle();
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

  testWidgets('the Plant and Sort by menus change what Apply sends',
      (tester) async {
    final sent = await openList(tester);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All plants'));
    await tester.pumpAndSettle();
    // Each plant shows its garden after its name; Thai basil is the only
    // one in Tebet Rooftop Garden.
    await tester.tap(
      find.textContaining('· Tebet Rooftop Garden', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thai basil'), findsOneWidget);

    await tester.tap(find.text('Recently updated'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tallest first', findRichText: true));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    final query = sent.last.url.queryParametersAll;
    expect(query['plant'], ['2']);
    expect(query['sort'], ['tallest']);
  });

  testWidgets('a pill shows the filter and its x removes it', (tester) async {
    final semantics = tester.ensureSemantics();
    final sent = await openList(tester);
    await setFilters(tester, stages: {Stage.flowering});

    // One pill only, so no Clear all.
    expect(find.text('Flowering'), findsOneWidget);
    expect(find.text('Clear all'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Remove Flowering filter'));
    await tester.pumpAndSettle();

    expect(find.text('Flowering'), findsNothing);
    expect(sent.last.url.queryParametersAll['stage'], isNull);
    semantics.dispose();
  });

  testWidgets('Clear all removes every filter but keeps the sort',
      (tester) async {
    final sent = await openList(tester);
    await setFilters(
      tester,
      plant: 2,
      healths: {Health.pest},
      sort: JournalSort.tallest,
    );

    expect(find.text('Thai basil'), findsOneWidget);
    expect(find.text('Pest or disease'), findsOneWidget);
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();

    expect(find.text('Thai basil'), findsNothing);
    final query = sent.last.url.queryParametersAll;
    expect(query['plant'], isNull);
    expect(query['health'], isNull);
    expect(query['sort'], ['tallest']);
  });

  testWidgets('no plants match shows a card that clears the filters',
      (tester) async {
    await openList(tester, noMatches: true);
    await setFilters(
      tester,
      stages: {Stage.harvested},
      healths: {Health.pest},
    );

    expect(find.text('No plants match these filters'), findsOneWidget);
    // Two Clear all: the one in the row and the card's button.
    await tester.tap(find.text('Clear all').last);
    await tester.pumpAndSettle();

    expect(find.text('No plants match these filters'), findsNothing);
    expect(find.textContaining('Rosella', findRichText: true), findsOneWidget);
  });
}
