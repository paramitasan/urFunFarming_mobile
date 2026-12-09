import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_list_screen.dart';
import 'package:urfunfarming_mobile/journal/screens/new_journal_screen.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// The entry the server sends back after saving one.
final entryJson = {
  'id': 50,
  'planting': 2,
  'date': '2026-10-24',
  'time': '07:30:00',
  'height_cm': 12,
  'stage': 'seedling',
  'health': 'healthy',
  'observation': 'First leaves.',
  'photos': [],
};

/// Bok choy's page after saving.
final detailJson = {
  ...plantJson(2, 'Bok choy', 'Balcony Pots'),
  'day_number': 54,
  'grower_name': 'Idris',
  'is_owner': true,
  'entries': [entryJson],
};

Map<String, Object?> plantJson(int id, String name, String garden) => {
      'id': id,
      'display_name': name,
      'garden_name': garden,
      'planting_date': '2026-09-01',
      'is_public': false,
    };

/// The journal list with a fake server, then the New journal form opened
/// from its + button. [server] answers the saves; every request it gets
/// lands in the returned list. With [pick], the form is opened with that
/// fake gallery instead, since the + button can't take one.
Future<List<http.Request>> openNewJournal(
  WidgetTester tester, {
  Future<http.Response> Function(http.Request)? server,
  Future<List<PhotoUpload>> Function(int limit)? pick,
  List<Object> journals = const [],
}) async {
  final journal = GlobalKey<NavigatorState>();
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      if (request.method == 'POST') {
        sent.add(request);
        return server!(request);
      }
      if (request.url.path == '/api/journal/plants/2/') {
        return reply(detailJson);
      }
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
      return reply({
        'count': journals.length,
        'page': 1,
        'num_pages': 1,
        'results': journals,
      });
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
          bottomNavigationBar: const Text('Bottom bar'),
          body: Navigator(
            key: journal,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const JournalListScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (pick == null) {
    await tester.tap(find.byTooltip('New journal').first);
  } else {
    journal.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => NewJournalScreen(pickPhotos: pick),
      ),
    );
  }
  await tester.pumpAndSettle();
  return sent;
}

/// Scrolls a button into view, then taps it. Step 2 is taller than the
/// screen.
Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Picks Bok choy in step 1 and goes on to step 2.
Future<void> goToStepTwo(WidgetTester tester) async {
  await tester.tap(find.text('Choose a plant'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Bok choy', findRichText: true));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

/// Fills step 1 (Bok choy, Public) and step 2 (12 cm), then opens step 3.
Future<void> goToStepThree(WidgetTester tester) async {
  await tester.tap(find.text('Choose a plant'));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining('Bok choy', findRichText: true));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Public'));
  await tapButton(tester, 'Next');
  await tester.enterText(find.byType(TextField), '12');
  await tapButton(tester, 'Next');
}

/// Writes the observation and taps Save.
Future<void> saveWith(WidgetTester tester, String observation) async {
  await tester.enterText(find.byType(TextField).first, observation);
  await tapButton(tester, 'Save');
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
    expect(find.text('Only you can see it.'), findsOneWidget);

    await tester.tap(find.text('Public'));
    await tester.pump();

    expect(find.text('Anyone can see it.'), findsOneWidget);
  });

  testWidgets('Back to journal returns to the list', (tester) async {
    await openNewJournal(tester);
    // Open over the whole app, like the other modules' forms.
    expect(find.text('Bottom bar'), findsNothing);
    await tester.tap(find.text('Back to journal'));
    await tester.pumpAndSettle();
    expect(find.text('Which plant?'), findsNothing);
    expect(find.text('Bottom bar'), findsOneWidget);
  });

  testWidgets('Next with a plant goes to step 2', (tester) async {
    await openNewJournal(tester);
    await goToStepTwo(tester);

    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(find.text('How is it doing?'), findsOneWidget);
    expect(find.text('Height *', findRichText: true), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('step 2 asks for the height before going on', (tester) async {
    await openNewJournal(tester);
    await goToStepTwo(tester);

    await tapButton(tester, 'Next');

    expect(
      find.text('Some required fields are empty. Fill them in to continue.'),
      findsOneWidget,
    );
    expect(find.text('Please enter the height in cm.'), findsOneWidget);
    expect(find.text('Step 2 of 3'), findsOneWidget);
  });

  testWidgets("step 2 stops a date before the plant's latest entry",
      (tester) async {
    // Bok choy is on the journal list with an entry far ahead (an old
    // typo), so today is before it.
    final sent = await openNewJournal(
      tester,
      journals: [
        {
          ...plantJson(2, 'Bok choy', 'Balcony Pots'),
          'entry_count': 1,
          'latest_entry': {
            ...entryJson,
            'date': '2099-12-31',
            'time': '07:30:00',
          },
        },
      ],
    );
    await goToStepTwo(tester);
    await tester.enterText(find.byType(TextField), '12');
    await tapButton(tester, 'Next');

    expect(
      find.text("This entry can't be before the latest entry "
          '(31 Dec 2099, 07:30).'),
      findsOneWidget,
    );
    expect(find.text('How is it doing?'), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('Back keeps the answers of step 1', (tester) async {
    await openNewJournal(tester);
    await goToStepTwo(tester);
    await tester.enterText(find.byType(TextField), '12');

    await tapButton(tester, 'Back');
    expect(find.text('Step 1 of 3'), findsOneWidget);
    expect(find.text('Bok choy'), findsOneWidget);

    // And the height is still there in step 2.
    await tapButton(tester, 'Next');
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('Save without an observation shows the errors', (tester) async {
    final sent = await openNewJournal(tester);
    await goToStepThree(tester);
    expect(find.text('What did you notice?'), findsOneWidget);

    await tapButton(tester, 'Save');

    expect(
      find.text('Some required fields are empty. Fill them in to save this '
          'entry.'),
      findsOneWidget,
    );
    expect(find.text('Please write what you noticed.'), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets(
      'Save sends the entry, then the visibility, then opens the '
      'plant', (tester) async {
    final sent = await openNewJournal(
      tester,
      server: (request) async => request.url.path.endsWith('/visibility/')
          ? reply({'is_public': true, 'message': 'Bok choy is now public.'})
          : reply(entryJson, 201),
    );
    await goToStepThree(tester);
    await saveWith(tester, 'First leaves.');

    expect(sent, hasLength(2));
    expect(sent[0].url.path, '/api/journal/entries/');
    final entry = jsonDecode(sent[0].body) as Map;
    expect(entry['planting'], 2);
    expect(entry['height_cm'], 12);
    expect(entry['observation'], 'First leaves.');
    expect(sent[1].url.path, '/api/journal/plants/2/visibility/');
    expect(jsonDecode(sent[1].body), {'is_public': true});

    expect(find.text('Journal saved.'), findsOneWidget);
    expect(find.text('What did you notice?'), findsNothing);
    expect(find.text('Bok choy'), findsWidgets);
    // The plant's page opens inside the journal, with the bars back.
    expect(find.byType(PlantDetailScreen), findsOneWidget);
    expect(find.text('Bottom bar'), findsOneWidget);
  });

  testWidgets('photos picked in step 3 are sent with the entry',
      (tester) async {
    final sent = await openNewJournal(
      tester,
      server: (request) async => request.url.path.endsWith('/visibility/')
          ? reply({'is_public': true, 'message': 'Bok choy is now public.'})
          : reply(entryJson, 201),
      pick: (limit) async => [
        PhotoUpload(name: 'sprout.jpg', bytes: Uint8List(3)),
        PhotoUpload(name: 'sprout.gif', bytes: Uint8List(3)),
      ],
    );
    await goToStepThree(tester);
    await tapButton(tester, 'Choose files');

    // The GIF is left out, the JPG becomes a tile.
    expect(find.text(photoFileProblem), findsOneWidget);
    expect(find.text('Add photos'), findsNothing);
    await saveWith(tester, 'First leaves.');

    expect(sent[0].url.path, '/api/journal/entries/');
    expect(sent[0].headers['content-type'], startsWith('multipart/form-data'));
    final body = latin1.decode(sent[0].bodyBytes);
    expect(body, contains('name="photos"; filename="sprout.jpg"'));
    expect(body, contains('name="planting"\r\n\r\n2'));
    // Then the visibility, as before.
    expect(sent[1].url.path, '/api/journal/plants/2/visibility/');
  });

  testWidgets('a server error on the height goes back to step 2',
      (tester) async {
    final sent = await openNewJournal(
      tester,
      server: (request) async => reply({
        'errors': {
          'height_cm': ['Ensure this value is greater than or equal to 0.'],
        },
      }, 400),
    );
    await goToStepThree(tester);
    await saveWith(tester, 'First leaves.');

    // Only the entry was sent; no visibility after a failed entry.
    expect(sent, hasLength(1));
    expect(find.text('Step 2 of 3'), findsOneWidget);
    expect(
      find.text('Ensure this value is greater than or equal to 0.'),
      findsOneWidget,
    );
  });

  testWidgets('if only the visibility fails, the plant still opens',
      (tester) async {
    final sent = await openNewJournal(
      tester,
      server: (request) async => request.url.path.endsWith('/visibility/')
          ? reply({'detail': 'Something went wrong.'}, 500)
          : reply(entryJson, 201),
    );
    await goToStepThree(tester);
    await saveWith(tester, 'First leaves.');

    expect(sent, hasLength(2));
    expect(
      find.text("Entry saved, but visibility didn't update. You can change "
          'it on the plant page.'),
      findsOneWidget,
    );
    // The form is gone, so Save can't make a second entry.
    expect(find.text('Save'), findsNothing);
    expect(find.text('What did you notice?'), findsNothing);
  });

  testWidgets('photo links must start with https', (tester) async {
    await openNewJournal(tester);
    await goToStepThree(tester);

    // The second field is the photo link, under the observation.
    await tester.enterText(
      find.byType(TextField).last,
      'http://example.com/a.jpg',
    );
    await tapButton(tester, 'Add link');

    expect(
      find.text('Please use a link that starts with https://.'),
      findsOneWidget,
    );
  });
}
