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

final detail = PlantDetail.fromJson({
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

/// The form on a phone-sized screen, with a fake server.
Future<List<http.Request>> openForm(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) server,
) async {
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
        home: Scaffold(body: EntryFormScreen(detail: detail)),
      ),
    ),
  );
  return sent;
}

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
}
