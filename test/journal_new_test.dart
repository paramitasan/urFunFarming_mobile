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

http.Response reply(Object body) => http.Response(jsonEncode(body), 200,
    headers: {'content-type': 'application/json'});

Map<String, Object?> plantJson(int id, String name, String garden) => {
      'id': id,
      'display_name': name,
      'garden_name': garden,
      'planting_date': '2026-09-01',
      'is_public': false,
    };

/// The journal list with a fake server, then the New journal form opened
/// from its + button.
Future<void> openNewJournal(WidgetTester tester) async {
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      if (request.url.path == '/api/journal/my-plants/') {
        return reply({
          'count': 2,
          'page': 1,
          'num_pages': 1,
          'results': [
            plantJson(1, 'Cherry tomato', 'Tebet Rooftop Garden'),
            plantJson(2, 'Bok choy', 'Balcony Pots'),
          ],
        });
      }
      return reply({'count': 0, 'page': 1, 'num_pages': 1, 'results': []});
    }),
    session: const MarketSession('abc', 'Idris', true),
  );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => JournalProvider(JournalApi(api))..loadList(),
      // Like the Journal tab: the journal's own navigator inside the page,
      // so its screens open under the app's bars.
      child: MaterialApp(
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const JournalListScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('New journal').first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Next without a plant shows the errors', (tester) async {
    await openNewJournal(tester);
    expect(find.text('Which plant?'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Choose a plant to continue.'), findsOneWidget);
    expect(find.text('Please choose a plant.'), findsOneWidget);
  });

  testWidgets('choosing a plant shows it and clears the errors',
      (tester) async {
    await openNewJournal(tester);
    await tester.tap(find.text('Next'));
    await tester.pump();

    await tester.tap(find.text('Choose a plant'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Bok choy', findRichText: true));
    await tester.pumpAndSettle();

    expect(find.text('Bok choy'), findsOneWidget);
    expect(find.text('Please choose a plant.'), findsNothing);
    expect(find.text('Choose a plant to continue.'), findsNothing);
  });

  testWidgets('Private is chosen first and Public changes the hint',
      (tester) async {
    await openNewJournal(tester);
    expect(find.text('Only you can see its journal.'), findsOneWidget);

    await tester.tap(find.text('Public'));
    await tester.pump();

    expect(
      find.text('Other growers and buyers can see its journal.'),
      findsOneWidget,
    );
  });

  testWidgets('Back to journal returns to the list', (tester) async {
    await openNewJournal(tester);
    await tester.tap(find.text('Back to journal'));
    await tester.pumpAndSettle();
    expect(find.text('Which plant?'), findsNothing);
  });
}
