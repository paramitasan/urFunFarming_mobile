import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_slot.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_viewer.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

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
    {'id': 2, 'src': 'https://example.test/b.jpg'},
    {'id': 3, 'src': 'https://example.test/c.jpg'},
  ],
};

final plant = JournalPlant.fromJson({
  'id': 7,
  'display_name': 'Cherry Tomato',
  'garden_name': 'Tebet Rooftop Garden',
  'planting_date': '2026-09-01',
  'is_public': true,
  'latest_entry': entryJson,
});

/// The plant's timeline with one entry of three photos.
Future<void> openTimeline(WidgetTester tester) async {
  final api = MarketApi(
    Uri.parse('https://example.test'),
    MockClient(
      (request) async => http.Response(
        jsonEncode({
          'id': 7,
          'display_name': 'Cherry Tomato',
          'garden_name': 'Tebet Rooftop Garden',
          'planting_date': '2026-09-01',
          'is_public': true,
          'day_number': 54,
          'grower_name': 'Mia',
          'is_owner': true,
          'entries': [entryJson],
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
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
        // Like the app: the plant page sits in the journal's own
        // Navigator, the viewer opens over everything.
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => PlantDetailScreen(plant: plant),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// A plain photo of the given size, made in the test.
Future<MemoryImage> plainPhoto(WidgetTester tester, int width, int height) {
  return tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF2E7D4A), BlendMode.src);
    final image = await recorder.endRecording().toImage(width, height);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return MemoryImage(png!.buffer.asUint8List());
  }).then((photo) => photo!);
}

/// The form's viewer with [photo], loaded and ready.
Future<void> openPhoto(WidgetTester tester, MemoryImage photo) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showFormPhotos(context, photos: [photo]),
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => precacheImage(photo, tester.element(find.byType(PageView))),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a photo opens the viewer at that photo', (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);

    await tester.tap(find.bySemanticsLabel('Photo 2'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Cherry Tomato · 92 cm'), findsOneWidget);
    expect(find.text('24 Oct 2026 · 07.30 · Fruiting'), findsOneWidget);
    expect(
      find.text('Swipe for more photos · swipe down to close'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the photo flies from its tile into the viewer and back',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    final tag = find.byWidgetPredicate(
      (widget) => widget is Hero && widget.tag == photoHeroTag(3, 1),
    );
    expect(tag, findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Photo 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150)); // mid flight
    expect(tester.takeException(), isNull);
    // While the photo flies, its tile is an empty space.
    expect(
      find.descendant(of: tag.first, matching: find.byType(PhotoSlot)),
      findsNothing,
    );
    await tester.pumpAndSettle();

    // The tile and the big photo share the tag.
    expect(tag, findsNWidgets(2));

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tag, findsOneWidget);
    semantics.dispose();
  });

  test('two entries never share a photo tag', () {
    expect(photoHeroTag(3, 0), isNot(photoHeroTag(4, 0)));
    expect(photoHeroTag(3, 0), isNot(photoHeroTag(3, 1)));
  });

  testWidgets('swiping shows the next photo, X closes', (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    semantics.dispose();
  });

  testWidgets('tapping the dark area around the photo closes the viewer',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);

    // An empty corner, away from the photo, the dots and the X.
    await tester.tapAt(const Offset(370, 830));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    semantics.dispose();
  });

  testWidgets('a wide photo: the space above it closes, the photo does not',
      (tester) async {
    await openPhoto(tester, await plainPhoto(tester, 600, 200));
    final box = tester.getRect(find.byType(PageView));

    await tester.tapAt(box.center);
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);

    await tester.tapAt(box.topCenter + const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
  });

  testWidgets('a tall photo fills the box, so its top stays open',
      (tester) async {
    await openPhoto(tester, await plainPhoto(tester, 200, 600));
    final box = tester.getRect(find.byType(PageView));

    await tester.tapAt(box.topCenter + const Offset(0, 20));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
  });

  testWidgets('zoomed in, a swipe moves inside the photo, double tap resets',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();

    // Pinch: two fingers moving apart.
    final center = tester.getCenter(find.byType(PageView));
    final left = await tester.startGesture(center - const Offset(20, 0));
    final right = await tester.startGesture(center + const Offset(20, 0));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await left.moveBy(const Offset(-15, 0));
      await right.moveBy(const Offset(15, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();

    // The info fades out while zoomed.
    final caption = find.ancestor(
      of: find.text('1 / 3'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(caption).opacity, 0);

    // A swipe pans the photo, it doesn't go to photo 2.
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);

    // Double tap: back to normal, and swiping works again.
    await tester.tap(find.byType(PageView));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(caption).opacity, 1);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('swiping down closes the viewer', (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(PageView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    semantics.dispose();
  });

  testWidgets('a link that fails shows the broken photo, not a crash',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openTimeline(tester);
    await tester.tap(find.bySemanticsLabel('Photo 3'));
    await tester.pumpAndSettle();

    // Tests can't load images, so every link fails here.
    expect(
      find.descendant(
        of: find.byType(PageView),
        matching: find.text("Couldn't load this image"),
      ),
      findsOneWidget,
    );
    expect(find.text('3 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
