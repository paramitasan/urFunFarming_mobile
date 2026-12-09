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
        if (down) return reply({'detail': 'This journal is private.'}, 403);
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
    expect(find.text('This journal is private.'), findsOneWidget);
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
}
