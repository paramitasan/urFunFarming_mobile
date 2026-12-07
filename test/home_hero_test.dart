import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';

import 'navigation_test.dart' show fakeMarketApi, growerSession;

const headline = 'Some of us grow.\nSome of us eat.\nMost of us do both.';

DateTime at(int hour) => DateTime(2026, 11, 20, hour);

Widget visitorShell() => MaterialApp(
    theme: appTheme(), home: AppShell(marketApi: fakeMarketApi(session: null)));

Future<void> pumpHero(WidgetTester tester, DateTime today) =>
    tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Scaffold(
        body: HomePage(isGrower: false, onOpen: (_) {}, today: today),
      ),
    ));

Finder inSky(String key) => find.descendant(
    of: find.byType(SkyScene), matching: find.byKey(ValueKey(key)));

void main() {
  testWidgets('a visitor gets the hero, not the greeting or growing tools',
      (tester) async {
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();

    expect(find.text(headline), findsOneWidget);
    expect(find.textContaining('Good '), findsNothing);
    expect(find.text('Growing tools'), findsNothing);
    expect(find.text('Around the neighborhood'), findsOneWidget);
  });

  testWidgets('a logged-in grower gets the greeting, not the hero',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: appTheme(),
        home: AppShell(marketApi: fakeMarketApi(session: growerSession))));
    await tester.pumpAndSettle();

    expect(find.byType(HomeHero), findsNothing);
    expect(find.text('Muhamad Idris.'), findsOneWidget);
    expect(find.text('Growing tools'), findsOneWidget);
  });

  testWidgets('Start growing opens the sign-up page with no role ticked',
      (tester) async {
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Start growing'));
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);
    for (final card in tester.widgetList<RoleCard>(find.byType(RoleCard))) {
      expect(card.selected, isFalse, reason: card.title);
    }

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text(headline), findsOneWidget);
  });

  testWidgets('Browse market opens the Market tab', (tester) async {
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppButton, 'Browse market'));
    await tester.pumpAndSettle();
    expect(find.byType(MarketScreen), findsOneWidget);
  });

  for (final (hour, period) in [
    (8, PartOfDay.morning),
    (14, PartOfDay.afternoon),
    (18, PartOfDay.evening),
    (22, PartOfDay.night),
  ]) {
    testWidgets('the hero has the ${period.name} sky at $hour:00',
        (tester) async {
      await pumpHero(tester, at(hour));
      final sky = tester.widget<SkyScene>(find.byType(SkyScene));
      expect(sky.period, period);
      expect(sky.hero, isTrue);
      final night = period == PartOfDay.night;
      expect(inSky('sun'), night ? findsNothing : findsOneWidget);
      expect(inSky('moon'), night ? findsOneWidget : findsNothing);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('at ${scale * 100}% text the buttons stay above the buildings',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpHero(tester, at(8));

      final skyline = tester.getRect(find.descendant(
          of: find.byType(SkyScene), matching: find.byType(SvgPicture)));
      final browse =
          tester.getRect(find.widgetWithText(AppButton, 'Browse market'));
      final cloud = tester.getRect(inSky('cloud'));
      expect(browse.bottom, lessThanOrEqualTo(skyline.top - 26));
      // The cloud keeps to the skyline as the card grows.
      expect(cloud.top, closeTo(skyline.top - 14, 1));
      expect(tester.takeException(), isNull);
    });
  }
}
