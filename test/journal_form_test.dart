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
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/photos_field.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

final detailJson = {
  'id': 7,
  'display_name': 'Cherry Tomato',
  'garden_name': 'Tebet Rooftop Garden',
  'planting_date': '2026-09-01',
  'is_public': true,
  'day_number': 90,
  'grower_name': 'Mia',
  'is_owner': true,
  'entries': [],
};

final detail = PlantDetail.fromJson(detailJson);

/// The form on a phone-sized screen, with a fake server. Opened from a
/// page behind it, so saving can go back like in the app.
Future<List<http.Request>> openForm(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) server, {
  JournalEntry? entry,
}) async {
  final sent = <http.Request>[];
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient((request) {
      sent.add(request);
      return server(request);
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
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: EntryFormScreen(detail: detail, entry: entry),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return sent;
}

// One entry as the API sends it, with two photos.
final entryJson = {
  'id': 3,
  'planting': 7,
  'date': '2026-10-24',
  'time': '07:30',
  'height_cm': 92.5,
  'stage': 'fruiting',
  'health': 'attention',
  'observation': 'First fruit set.',
  'photos': [
    {'id': 11, 'src': 'https://example.test/a.jpg'},
    {'id': 12, 'src': 'https://example.test/b.jpg'},
  ],
};

/// Jumps the form's list to the bottom, where the photos and Save are.
Future<void> scrollToBottom(WidgetTester tester) async {
  final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
  list.position.jumpTo(list.position.maxScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> tapSave(WidgetTester tester) async {
  await scrollToBottom(tester);
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('saving an empty form shows the messages and sends nothing',
      (tester) async {
    final sent = await openForm(tester, (_) async => reply({}));
    await tapSave(tester);

    expect(
        find.textContaining('Some required fields are empty'), findsOneWidget);
    expect(find.text(heightRequired), findsOneWidget);
    expect(find.text(observationRequired), findsOneWidget);
    expect(sent, isEmpty);
  });

  testWidgets('a server error shows under its field', (tester) async {
    await openForm(tester, (request) async {
      if (request.method == 'POST') {
        return reply({
          'errors': {
            'date': ["The date can't be in the future."],
          },
        }, 400);
      }
      return reply({});
    });
    await tester.enterText(find.byType(TextField).at(0), '92');
    await tester.enterText(find.byType(TextField).at(1), 'First flowers.');
    await tapSave(tester);

    expect(find.text("The date can't be in the future."), findsOneWidget);
    // Still on the form, so nothing typed is lost.
    expect(find.byType(EntryFormScreen), findsOneWidget);
  });

  testWidgets('no overflow with the keyboard open', (tester) async {
    await openForm(tester, (_) async => reply({}));
    // A 300 px keyboard over the bottom of the screen.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.showKeyboard(find.byType(TextField).at(1));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('photo links are checked before they are added', (tester) async {
    await openForm(tester, (_) async => reply({}));
    final linkField = find.widgetWithText(TextField, 'Paste image link');
    final addLink = find.text('Add link');

    await tester.enterText(linkField, 'not a link');
    await scrollToBottom(tester);
    await tester.tap(addLink);
    await tester.pumpAndSettle();
    expect(find.text('Please paste a valid image link.'), findsOneWidget);

    // Tests have no internet, so every picture fails to load, like a
    // Google Drive link would.
    await tester.enterText(linkField, 'example.com/tomato.jpg');
    await tester.tap(addLink);
    await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 200),
        ));
    await tester.pumpAndSettle();
    expect(find.text(brokenLink), findsOneWidget);
    // Not added: the Add photos box is still there.
    expect(find.text('Add photos'), findsOneWidget);
  });

  testWidgets('editing fills the form and saves the changes', (tester) async {
    final sent = await openForm(
      tester,
      (request) async => switch (request.method) {
        'PUT' => reply(entryJson),
        _ when request.url.path == '/api/journal/plants/7/' => reply({
            ...detailJson,
            'entries': [entryJson]
          }),
        _ => reply({'count': 0, 'page': 1, 'num_pages': 1, 'results': []}),
      },
      entry: JournalEntry.fromJson(entryJson),
    );

    expect(find.text('Edit entry · 24 Oct 2026 · 07.30'), findsOneWidget);
    expect(find.text('92.5'), findsOneWidget);
    expect(find.text('First fruit set.'), findsOneWidget);

    // Take off the first photo, then save.
    await scrollToBottom(tester);
    await tester.tap(find.bySemanticsLabel('Remove photo 1'));
    await tapSave(tester);

    final put = sent.firstWhere((r) => r.method == 'PUT');
    expect(put.url.path, '/api/journal/entries/3/');
    final body = jsonDecode(put.body) as Map;
    expect(body['height_cm'], 92.5);
    expect(body['health'], 'attention');
    expect(body['remove_photos'], [11]);
    expect(find.text('Changes saved.'), findsOneWidget);
  });

  testWidgets('delete from the edit form asks first, then goes back',
      (tester) async {
    final sent = await openForm(
      tester,
      (request) async => switch (request.method) {
        'DELETE' => http.Response('', 204),
        _ when request.url.path == '/api/journal/plants/7/' =>
          reply(detailJson),
        _ => reply({'count': 0, 'page': 1, 'num_pages': 1, 'results': []}),
      },
      entry: JournalEntry.fromJson(entryJson),
    );
    await scrollToBottom(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this entry?'), findsOneWidget);
    // Nothing is sent until it is confirmed.
    expect(sent.where((r) => r.method == 'DELETE'), isEmpty);

    await tester.tap(find.text('Delete entry'));
    await tester.pumpAndSettle();
    final delete = sent.singleWhere((r) => r.method == 'DELETE');
    expect(delete.url.path, '/api/journal/entries/3/');
    expect(find.byType(EntryFormScreen), findsNothing);
    expect(find.text('Entry deleted.'), findsOneWidget);
  });
}
