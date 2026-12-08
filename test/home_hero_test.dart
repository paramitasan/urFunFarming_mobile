import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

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

/// A view tall enough to build the whole visitor Home.
void tallView(WidgetTester tester, [double width = 390]) {
  tester.view.physicalSize = Size(width, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder stepIcon(String asset) => find.byWidgetPredicate((w) =>
    w is Container &&
    w.child is SvgIcon &&
    (w.child! as SvgIcon).asset == asset);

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
    // The hero's buttons lead to the neighborhood; the tiles are for users.
    expect(find.text('Around the neighborhood'), findsNothing);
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

  testWidgets('the How it works steps are not links', (tester) async {
    tallView(tester, 800);
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();
    final steps = find.byType(HowItWorks);
    expect(find.descendant(of: steps, matching: find.byType(InkWell)),
        findsNothing);
    for (final tool in [
      'My gardens',
      'Plant journal',
      'Plant care',
      'Market'
    ]) {
      await tester.tap(find.descendant(of: steps, matching: find.text(tool)));
      await tester.pumpAndSettle();
      expect(find.byType(HomeHero), findsOneWidget, reason: tool);
    }
    for (final page in [GardensPage, JournalPage, CarePage, MarketScreen]) {
      expect(find.byType(page), findsNothing);
    }
  });

  testWidgets('the line runs from icon to icon', (tester) async {
    tallView(tester);
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();

    final icons = [
      for (final name in ['gardens', 'journal', 'care', 'market'])
        tester.getRect(stepIcon('assets/icons/tile_$name.svg').last),
    ];
    final lines = find.byKey(const ValueKey('step line'));
    expect(lines, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      final line = tester.getRect(lines.at(i));
      expect(line.width, 2);
      expect(line.center.dx, icons[i].center.dx);
      expect(line.top, icons[i].bottom);
      expect(line.bottom, icons[i + 1].top);
    }
    // Figma: icons 20 px apart from row to row, plus the step's 98 px.
    final card = tester.getRect(find
        .descendant(
            of: find.byType(HowItWorks), matching: find.byType(Material))
        .first);
    expect(icons.first.topLeft - card.topLeft, const Offset(17, 19));
  });

  testWidgets('visitor sections are 28 px apart, a user\'s 20 px',
      (tester) async {
    tallView(tester);
    await tester.pumpWidget(visitorShell());
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.byType(HowItWorks)).dy -
            tester.getBottomLeft(find.byType(HomeHero)).dy,
        28);

    await tester.pumpWidget(MaterialApp(
        theme: appTheme(),
        home: AppShell(
            key: UniqueKey(),
            marketApi: fakeMarketApi(session: growerSession))));
    await tester.pumpAndSettle();
    expect(
        tester.getTopLeft(find.text('Growing tools')).dy -
            tester.getBottomLeft(find.byType(SkyScene)).dy,
        20);
    expect(find.byType(HowItWorks), findsNothing);
  });
}
