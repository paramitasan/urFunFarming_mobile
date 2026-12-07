import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';

DateTime at(int hour, [int minute = 0]) => DateTime(2026, 11, 20, hour, minute);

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

  for (final (hour, greeting) in [
    (8, 'Good morning,'),
    (14, 'Good afternoon,'),
    (18, 'Good evening,'),
    (22, 'Good night,'),
  ]) {
    testWidgets('Home says "$greeting" at $hour:00', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: HomePage(isGrower: true, onOpen: (_) {}, today: at(hour)),
        ),
      ));
      expect(find.text(greeting), findsOneWidget);
      expect(find.text('Fri, 20 Nov · Grower and buyer'), findsOneWidget);
    });
  }
}
