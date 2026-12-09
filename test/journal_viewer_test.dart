import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/widgets/add_button.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

final entryJson = {
  'id': 3,
  'planting': 7,
  'date': '2026-10-24',
  'time': '07:30:00',
  'height_cm': 92,
  'stage': 'fruiting',
  'health': 'healthy',
  'observation': 'First 6 fruits set on the lower truss.',
  'photos': [
    {'id': 1, 'src': 'https://example.test/a.jpg'},
  ],
};

/// Idris's plant as someone else sees it.
Map<String, Object?> detailJson({List<Object> entries = const []}) => {
      'id': 7,
      'display_name': 'Cherry Tomato',
      'garden_name': 'Tebet Rooftop Garden',
      'planting_date': '2026-09-12',
      'is_public': true,
      'day_number': 54,
      'grower_name': 'Idris',
      'is_owner': false,
      'entries': entries,
    };

final plant = JournalPlant.fromJson({
  'id': 7,
  'display_name': 'Cherry Tomato',
  'garden_name': 'Tebet Rooftop Garden',
  'planting_date': '2026-09-12',
  'is_public': true,
});

/// The viewer's page for plant 7. [session] is null for a visitor.
/// Every request lands in the returned list.
Future<List<http.Request>> openViewer(
  WidgetTester tester,
  http.Response Function(http.Request) server, {
  MarketSession? session,
}) async {
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) async {
      sent.add(request);
      return server(request);
    }),
    session: session,
  );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => JournalProvider(JournalApi(api)),
      child: MaterialApp(
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => PlantDetailScreen(plant: plant, readOnly: true),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return sent;
}

/// Nothing on the page lets the viewer change the journal.
void expectReadOnly() {
  expect(find.bySemanticsLabel('Journal menu'), findsNothing);
  expect(find.bySemanticsLabel('Entry menu'), findsNothing);
  expect(find.byType(AddButton), findsNothing);
}

void main() {
  testWidgets('a visitor sees the timeline, without a token', (tester) async {
    final semantics = tester.ensureSemantics();
    final sent = await openViewer(
      tester,
      (_) => reply(detailJson(entries: [entryJson])),
    );

    expect(sent.single.url.path, '/api/journal/plants/7/');
    expect(sent.single.headers['Authorization'], isNull);
    expect(find.text('Grown by Idris · Started 12 Sep 2026'), findsOneWidget);
    expect(find.text('First 6 fruits set on the lower truss.'), findsOneWidget);
    expectReadOnly();

    // The photo viewer still opens.
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 1'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a buyer sees the same, with their token', (tester) async {
    final semantics = tester.ensureSemantics();
    final sent = await openViewer(
      tester,
      (_) => reply(detailJson(entries: [entryJson])),
      session: const MarketSession('rina', 'Rina Putri', false),
    );

    expect(sent.single.headers['Authorization'], 'Token rina');
    expect(find.text('Grown by Idris · Started 12 Sep 2026'), findsOneWidget);
    expect(find.text('First 6 fruits set on the lower truss.'), findsOneWidget);
    expectReadOnly();
    semantics.dispose();
  });

  testWidgets('with no entries yet there is nothing to add', (tester) async {
    final semantics = tester.ensureSemantics();
    await openViewer(tester, (_) => reply(detailJson()));

    expect(find.text('No entries yet'), findsOneWidget);
    expect(
      find.text("Idris hasn't logged anything for Cherry Tomato yet. Check "
          'back later to see how it grows.'),
      findsOneWidget,
    );
    expect(find.text('Add first entry'), findsNothing);
    expectReadOnly();
    semantics.dispose();
  });

  testWidgets('a private journal shows the private notice', (tester) async {
    final semantics = tester.ensureSemantics();
    // The server still sends the plant, but no entries.
    await openViewer(
      tester,
      (_) => reply({...detailJson(), 'is_public': false}),
      session: const MarketSession('rina', 'Rina Putri', false),
    );

    expect(find.text('This journal is private'), findsOneWidget);
    expect(
      find.text("Idris keeps the journal for Cherry Tomato private, so its "
          "entries can't be shown. You can still see the other plants in "
          "Idris's garden."),
      findsOneWidget,
    );
    expect(find.text('Grown by Idris · Started 12 Sep 2026'), findsOneWidget);
    // Figma: no Timeline heading and no "No entries yet".
    expect(find.text('Timeline'), findsNothing);
    expect(find.text('No entries yet'), findsNothing);
    expectReadOnly();

    await tester.tap(find.text("View Idris's garden"));
    await tester.pump();
    expect(find.text('Garden pages are coming soon.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('no access (403) shows the message without Try again',
      (tester) async {
    await openViewer(
      tester,
      (_) => reply({'detail': "You don't have access to this plant."}, 403),
    );

    expect(find.text("Couldn't load this journal"), findsOneWidget);
    expect(find.text("You don't have access to this plant."), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('other errors keep Try again', (tester) async {
    var down = true;
    await openViewer(
      tester,
      (_) => down
          ? reply({'detail': 'Server error.'}, 500)
          : reply(detailJson(entries: [entryJson])),
    );
    expect(find.text('Try again'), findsOneWidget);

    down = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('First 6 fruits set on the lower truss.'), findsOneWidget);
  });

  testWidgets('even the owner gets no tools in the viewer page',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openViewer(
      tester,
      (_) => reply({
        ...detailJson(entries: [entryJson]),
        'is_owner': true,
      }),
      session: const MarketSession('idris', 'Idris', true),
    );

    expectReadOnly();
    semantics.dispose();
  });
}
