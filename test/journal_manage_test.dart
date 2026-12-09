import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_list_screen.dart';
import 'package:urfunfarming_mobile/journal/widgets/add_button.dart';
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
      'id': 7,
      'display_name': 'Rosella',
      'garden_name': 'Balcony Pots',
      'planting_date': '2026-09-01',
      'is_public': true,
      'entry_count': 0,
      'latest_entry': null,
    },
  ],
};

/// The list with one public journal, already in managing mode. Every
/// POST and DELETE lands in the returned list.
Future<List<http.Request>> openManaging(WidgetTester tester) async {
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      if (request.method == 'POST') {
        sent.add(request);
        return reply(
            {'is_public': false, 'message': 'Rosella is now private.'});
      }
      if (request.method == 'DELETE') {
        sent.add(request);
        return reply({
          'message': 'Entries deleted',
          'detail': "Rosella's entries were removed. The plant stays in My "
              'gardens.',
        });
      }
      if (request.url.path == '/api/journal/plants/7/') {
        return reply({
          ...(listJson['results']! as List).first as Map,
          'is_public': false,
          'day_number': 54,
          'grower_name': 'Idris',
          'is_owner': true,
          'entries': [],
        });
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
  await tester.tap(find.byTooltip('Manage'));
  await tester.pumpAndSettle();
  return sent;
}

void main() {
  testWidgets('Manage shows Done, the hint and the card buttons',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openManaging(tester);

    expect(find.text('Done'), findsOneWidget);
    expect(
      find.text('Switch Public or Private, or delete a plant journal.'),
      findsOneWidget,
    );
    expect(find.byType(AddButton), findsNothing);
    expect(
      find.bySemanticsLabel('Rosella is public. Make it private'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Delete Rosella journal'), findsOneWidget);
    // The round button shows it, so the card's "Public" goes.
    expect(find.text('Public'), findsNothing);

    // Tapping the card itself does nothing while managing.
    await tester.tap(find.textContaining('Rosella', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
    expect(find.byType(AddButton), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the visibility button switches the journal', (tester) async {
    final semantics = tester.ensureSemantics();
    final sent = await openManaging(tester);

    await tester.tap(
      find.bySemanticsLabel('Rosella is public. Make it private'),
    );
    await tester.pumpAndSettle();

    expect(sent.single.url.path, '/api/journal/plants/7/visibility/');
    expect(jsonDecode(sent.single.body), {'is_public': false});
    expect(find.text('Rosella is now private.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the delete button asks first, then deletes', (tester) async {
    final semantics = tester.ensureSemantics();
    final sent = await openManaging(tester);

    await tester.tap(find.bySemanticsLabel('Delete Rosella journal'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this plant journal?'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.tap(find.text('Delete journal'));
    await tester.pumpAndSettle();

    expect(sent.single.method, 'DELETE');
    expect(sent.single.url.path, '/api/journal/plants/7/entries/');
    expect(
      find.text("Rosella's entries were removed. The plant stays in My "
          'gardens.'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
