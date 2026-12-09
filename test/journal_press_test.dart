import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/photos_field.dart';
import 'package:urfunfarming_mobile/journal/widgets/stage_header.dart';

/// Like the group's buttons, a tap shades the button. Flutter draws that
/// shade on the nearest Material, so it must sit inside the widget, above
/// its colour, not on the page behind it.
void expectShadeInside(WidgetTester tester, Finder button, Type widget) {
  final material = find.ancestor(of: button, matching: find.byType(Material));
  expect(
    find.descendant(of: find.byType(widget), matching: material.first),
    findsOneWidget,
  );
}

// InkWell is a kind of InkResponse, so this finds both.
final tapArea = find.byWidgetPredicate((widget) => widget is InkResponse);

void main() {
  final entry = JournalEntry.fromJson({
    'id': 3,
    'planting': 7,
    'date': '2026-10-24',
    'time': '07:30:00',
    'height_cm': 92,
    'stage': 'fruiting',
    'health': 'healthy',
    'observation': 'Fruits set.',
    'photos': [],
  });

  testWidgets('header, entry menu and photo buttons show the tap shade',
      (tester) async {
    // Tall enough for everything to be built.
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              StageHeader(
                stage: Stage.fruiting,
                name: 'Cherry Tomato',
                gardenName: 'Tebet Rooftop Garden',
                onBack: () {},
                onMenu: () {},
              ),
              EntryCard(entry: entry, previous: null, onMenu: () {}),
              PhotosField(
                links: const [],
                onAdd: (_) {},
                onRemove: (_) {},
                uploads: [PhotoUpload(name: 'a.jpg', bytes: Uint8List(3))],
                onPick: (_) {},
                onRemoveUpload: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    final headerButtons = find.descendant(
      of: find.byType(StageHeader),
      matching: tapArea,
    );
    expectShadeInside(tester, headerButtons.first, StageHeader);
    expectShadeInside(tester, headerButtons.last, StageHeader);
    expectShadeInside(
      tester,
      find.descendant(
        of: find.byType(EntryCard),
        matching: tapArea,
      ),
      EntryCard,
    );
    // The remove badge and the + Add tile.
    final photoButtons = find.descendant(
      of: find.byType(Wrap),
      matching: tapArea,
    );
    expect(photoButtons, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final material = find.ancestor(
        of: photoButtons.at(i),
        matching: find.byType(Material),
      );
      expect(
        find.descendant(of: find.byType(Wrap), matching: material.first),
        findsOneWidget,
      );
    }
  });
}
