import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/entry_form_screen.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/widgets/add_button.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

// The plant as the list sends it.
final plant = JournalPlant.fromJson({
  'id': 7,
  'display_name': 'Cherry Tomato',
  'garden_name': 'Tebet Rooftop Garden',
  'planting_date': '2026-09-01',
  'is_public': true,
  'entry_count': 0,
  'latest_entry': null,
});

void main() {
  testWidgets('a failed load shows the error card, then Try again loads it',
      (tester) async {
    final semantics = tester.ensureSemantics();
    var down = true;
    final api = MarketApi(
      Uri.parse('https://example.test'),
      MockClient((request) async {
        if (down) return reply({'detail': 'Something went wrong.'}, 500);
        return reply({
          'id': 7,
          'display_name': 'Cherry Tomato',
          'garden_name': 'Tebet Rooftop Garden',
          'planting_date': '2026-09-01',
          'is_public': true,
          'day_number': 90,
          'grower_name': 'Mia',
          'is_owner': true,
          'entries': [],
        });
      }),
      session: const MarketSession('abc', 'Mia', true),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => JournalProvider(JournalApi(api)),
        child: MaterialApp(
          home: Scaffold(body: PlantDetailScreen(plant: plant)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Figma: the server's message, Try again, and no menu, sort or +.
    expect(find.text("Couldn't load this journal"), findsOneWidget);
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('Newest first'), findsNothing);
    expect(find.bySemanticsLabel('Journal menu'), findsNothing);
    expect(find.byType(AddButton), findsNothing);

    down = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load this journal"), findsNothing);
    expect(find.text('No entries yet'), findsOneWidget);
    expect(find.byType(AddButton), findsOneWidget);

    // The gardens module has no page yet, so the chip only says so.
    await tester.tap(find.text('Tebet Rooftop Garden'));
    await tester.pump();
    expect(find.text('Garden pages are coming soon.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Delete journal asks first, then goes back to the list',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final deletes = <http.Request>[];
    final api = MarketApi(
      Uri.parse('https://example.test'),
      MockClient((request) async {
        if (request.method == 'DELETE') {
          deletes.add(request);
          return reply({
            'message': 'Entries deleted',
            'detail': "Cherry Tomato's entries were removed. The plant "
                'stays in My gardens.',
          });
        }
        if (request.url.path == '/api/journal/') {
          return reply({'count': 0, 'page': 1, 'num_pages': 1, 'results': []});
        }
        return reply({
          'id': 7,
          'display_name': 'Cherry Tomato',
          'garden_name': 'Tebet Rooftop Garden',
          'planting_date': '2026-09-01',
          'is_public': true,
          'day_number': 90,
          'grower_name': 'Mia',
          'is_owner': true,
          'entries': [],
        });
      }),
      session: const MarketSession('abc', 'Mia', true),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => JournalProvider(JournalApi(api)),
        child: MaterialApp(
          home: Scaffold(
            // Like the Journal tab: the plant opened from the list.
            body: Navigator(
              onGenerateInitialRoutes: (_, __) => [
                MaterialPageRoute<void>(
                  builder: (_) => const Center(child: Text('The list')),
                ),
                MaterialPageRoute<void>(
                  builder: (_) => PlantDetailScreen(plant: plant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tapping the dark area above the menu closes it.
    await tester.tap(find.bySemanticsLabel('Journal menu'));
    await tester.pumpAndSettle();
    expect(find.text('Delete journal'), findsOneWidget);
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(find.text('Delete journal'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Journal menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete journal'));
    await tester.pumpAndSettle();

    // Figma: the sheet says the plant stays, and nothing is sent yet.
    expect(find.text('Delete this plant journal?'), findsOneWidget);
    expect(deletes, isEmpty);

    await tester.tap(find.text('Delete journal').last);
    await tester.pumpAndSettle();

    expect(deletes.single.url.path, '/api/journal/plants/7/entries/');
    expect(find.text('The list'), findsOneWidget);
    expect(
      find.text("Cherry Tomato's entries were removed. The plant stays in "
          'My gardens.'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the entry form opens over the whole app, without the bars',
      (tester) async {
    final api = MarketApi(
      Uri.parse('https://example.test'),
      MockClient(
        (request) async => reply({
          'id': 7,
          'display_name': 'Cherry Tomato',
          'garden_name': 'Tebet Rooftop Garden',
          'planting_date': '2026-09-01',
          'is_public': true,
          'day_number': 90,
          'grower_name': 'Mia',
          'is_owner': true,
          'entries': [],
        }),
      ),
      session: const MarketSession('abc', 'Mia', true),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => JournalProvider(JournalApi(api)),
        child: MaterialApp(
          // Like the app: the journal's own Navigator inside the shell,
          // with the shell's bars around it.
          home: Scaffold(
            appBar: AppBar(title: const Text('App bar')),
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => PlantDetailScreen(plant: plant),
              ),
            ),
            bottomNavigationBar: const Text('Bottom bar'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bottom bar'), findsOneWidget);

    await tester.tap(find.text('Add first entry'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryFormScreen), findsOneWidget);
    expect(find.text('Bottom bar'), findsNothing);
    expect(find.text('App bar'), findsNothing);

    // Back: the plant's page with the bars again.
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.text('Bottom bar'), findsOneWidget);
  });
}
