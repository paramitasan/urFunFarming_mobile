import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';

DateTime at(int hour, [int minute = 0]) => DateTime(2026, 11, 20, hour, minute);

Future<void> pumpHome(WidgetTester tester, DateTime today) =>
    tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Scaffold(
        body: HomePage(
          isGrower: true,
          onOpen: (_) {},
          userName: 'Muhamad Idris',
          roles: 'Grower and buyer',
          today: today,
        ),
      ),
    ));

void main() {
  test('each period starts and ends at the right time', () {
    final expected = {
      at(0): PartOfDay.night,
      at(4, 59): PartOfDay.night,
      at(5): PartOfDay.morning,
      at(11, 59): PartOfDay.morning,
      at(12): PartOfDay.afternoon,
      at(16, 59): PartOfDay.afternoon,
      at(17): PartOfDay.evening,
      at(19, 59): PartOfDay.evening,
      at(20): PartOfDay.night,
      at(23, 59): PartOfDay.night,
    };
    expected.forEach((time, period) {
      expect(PartOfDay.of(time), period, reason: '$time');
    });
  });

  for (final (hour, greeting, period) in [
    (8, 'Good morning,', PartOfDay.morning),
    (14, 'Good afternoon,', PartOfDay.afternoon),
    (18, 'Good evening,', PartOfDay.evening),
    (22, 'Good night,', PartOfDay.night),
  ]) {
    testWidgets(
        'Home says "$greeting" under the ${period.name} sky at $hour:00',
        (tester) async {
      await pumpHome(tester, at(hour));
      expect(find.text(greeting), findsOneWidget);
      expect(find.text('Fri, 20 Nov · Grower and buyer'), findsOneWidget);
      expect(tester.widget<SkyScene>(find.byType(SkyScene)).period, period);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('at ${scale * 100}% text the words stay above the buildings',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpHome(tester, at(8));

      final card = tester.getRect(find.byType(SkyScene));
      final skyline = tester.getRect(find.descendant(
          of: find.byType(SkyScene), matching: find.byType(SvgPicture)));
      final meta = tester.getRect(find.text('Fri, 20 Nov · Grower and buyer'));
      expect(card.width, 350);
      expect(skyline.height, 112);
      expect(skyline.bottom, card.bottom);
      expect(meta.bottom, lessThanOrEqualTo(skyline.top + 32));
      expect(tester.takeException(), isNull);
    });
  }
}
