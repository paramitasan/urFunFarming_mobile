import 'dart:convert';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/explore/screens/explore_page.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_page.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/bottom_bars.dart';
import 'package:urfunfarming_mobile/widgets/floating_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/home_tile.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// A marketplace API that answers every request with an empty catalog.
MarketApi fakeMarketApi() => MarketApi(
    Uri.parse('https://example.test'),
    MockClient((_) async => http.Response(
        jsonEncode({'count': 0, 'page': 1, 'pages': 1, 'results': []}), 200,
        headers: {'content-type': 'application/json'})));

Widget shell({bool isGrower = true}) => MaterialApp(
    theme: appTheme(),
    home: AppShell(isGrower: isGrower, marketApi: fakeMarketApi()));

Finder mainTab(String label) =>
    find.descendant(of: find.byType(MainNavBar), matching: find.text(label));

Finder growerTool(String label) => find.descendant(
    of: find.byType(GrowerToolsBar), matching: find.text(label));

void main() {
  testWidgets('the app starts on Home', (tester) async {
    await tester.pumpWidget(MyApp(marketApi: fakeMarketApi()));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(
        find.textContaining(
            RegExp(r'^Good (morning|afternoon|evening|night),$')),
        findsOneWidget);
    // find.bySemanticsLabel misses it on Flutter 3.24.5.
    expect(
        find.byWidgetPredicate(
            (w) => w is Image && w.semanticLabel == 'UrFunFarming'),
        findsOneWidget);
  });

  testWidgets('each main tab opens its page', (tester) async {
    await tester.pumpWidget(shell());

    for (final (label, page) in [
      ('Market', MarketScreen),
      ('Forum', ForumPage),
      ('Explore', ExplorePage),
      ('Home', HomePage),
    ]) {
      await tester.tap(mainTab(label));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget, reason: '$label tab');
    }
  });

  testWidgets('each grower tool opens its page', (tester) async {
    await tester.pumpWidget(shell());

    for (final (label, page) in [
      ('My gardens', GardensPage),
      ('Plant journal', JournalPage),
      ('Plant care', CarePage),
    ]) {
      await tester.tap(growerTool(label));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsOneWidget, reason: '$label tool');
      expect(find.byType(HomePage), findsNothing);
    }
  });

  testWidgets('the grower bar is hidden for non-growers', (tester) async {
    await tester.pumpWidget(shell(isGrower: false));
    await tester.pumpAndSettle();

    expect(find.byType(GrowerToolsBar), findsNothing);
    expect(find.byType(MainNavBar), findsOneWidget);
    expect(find.text('Growing tools'), findsNothing);
    expect(find.text('Around the neighborhood'), findsOneWidget);
  });

  for (final scale in [1.0, 1.15, 1.3, 1.5, 2.0]) {
    testWidgets(
        'Home has no layout errors at ${(scale * 100).round()}% font size',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: AppShell(isGrower: true, marketApi: fakeMarketApi())));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  group('bottom bars', () {
    Finder item(Type bar, String label) => find.descendant(
        of: find.byType(bar), matching: find.widgetWithText(NavBarItem, label));

    Color pillFill(WidgetTester tester, Type bar, String label) => tester
        .widget<Material>(find
            .descendant(of: item(bar, label), matching: find.byType(Material))
            .first)
        .color!;

    Color labelColor(WidgetTester tester, Type bar, String label) => tester
        .widget<Text>(
            find.descendant(of: item(bar, label), matching: find.text(label)))
        .style!
        .color!;

    testWidgets('the main bar is 64 high with 50 high items', (tester) async {
      await tester.pumpWidget(shell());

      expect(tester.getSize(find.byType(MainNavBar)).height, 64);
      final items = find.descendant(
          of: find.byType(MainNavBar), matching: find.byType(NavBarItem));
      expect(items, findsNWidgets(4));
      for (final item in tester.widgetList(items)) {
        expect(tester.getSize(find.byWidget(item)).height, 50);
      }
      // The icon sits above the label.
      final icon = find.descendant(
          of: item(MainNavBar, 'Market'), matching: find.byType(SvgIcon));
      expect(tester.getSize(icon), const Size(22, 22));
      expect(tester.getBottomLeft(icon).dy,
          lessThanOrEqualTo(tester.getTopLeft(mainTab('Market')).dy));
    });

    testWidgets('the grower bar is slimmer, with icons beside the labels',
        (tester) async {
      await tester.pumpWidget(shell());

      expect(tester.getSize(find.byType(GrowerToolsBar)).height, 46);
      expect(tester.getSize(find.byType(GrowerToolsBar)).width,
          tester.getSize(find.byType(MainNavBar)).width);
      for (final label in ['My gardens', 'Plant journal', 'Plant care']) {
        final tool = item(GrowerToolsBar, label);
        final pill =
            find.descendant(of: tool, matching: find.byType(Material)).first;
        expect(tester.getSize(pill).height, 36, reason: label);
        final icon = find.descendant(of: tool, matching: find.byType(SvgIcon));
        expect(tester.getSize(icon), const Size(16, 16), reason: label);
        expect(tester.getTopLeft(growerTool(label)).dx,
            tester.getTopRight(icon).dx + 6,
            reason: label);
        expect(tester.getCenter(icon).dy, tester.getCenter(pill).dy,
            reason: label);
      }
    });

    testWidgets('a grower tool takes taps over the full bar height',
        (tester) async {
      await tester.pumpWidget(shell());

      final bar = tester.getRect(find.byType(GrowerToolsBar));
      final tool = tester.getRect(item(GrowerToolsBar, 'Plant care'));
      expect(tool.height, 44);
      await tester.tapAt(Offset(tool.center.dx, bar.top + 2));
      await tester.pumpAndSettle();
      expect(find.byType(CarePage), findsOneWidget);
    });

    testWidgets('the active grower tool gets the pale pill', (tester) async {
      await tester.pumpWidget(shell());
      await tester.tap(growerTool('My gardens'));
      await tester.pumpAndSettle();

      expect(
          pillFill(tester, GrowerToolsBar, 'My gardens'), AppColors.navActive);
      expect(
          labelColor(tester, GrowerToolsBar, 'My gardens'), AppColors.forest);
      expect(
          pillFill(tester, GrowerToolsBar, 'Plant care'), Colors.transparent);
      expect(labelColor(tester, GrowerToolsBar, 'Plant care'), AppColors.muted);
    });

    testWidgets('the grower bar shows only in the Home section',
        (tester) async {
      await tester.pumpWidget(shell());

      for (final (label, shown) in [
        ('Market', false),
        ('Forum', false),
        ('Explore', false),
        ('Home', true),
      ]) {
        await tester.tap(mainTab(label));
        await tester.pumpAndSettle();
        expect(
            find.byType(GrowerToolsBar), shown ? findsOneWidget : findsNothing,
            reason: label);
      }
      for (final tool in ['My gardens', 'Plant journal', 'Plant care']) {
        await tester.tap(growerTool(tool));
        await tester.pumpAndSettle();
        expect(find.byType(GrowerToolsBar), findsOneWidget, reason: tool);
      }
    });

    testWidgets('Home stays active on the grower tools', (tester) async {
      await tester.pumpWidget(shell());

      // On Home itself no grower tool is active.
      for (final tool in ['My gardens', 'Plant journal', 'Plant care']) {
        expect(pillFill(tester, GrowerToolsBar, tool), Colors.transparent);
      }
      expect(pillFill(tester, MainNavBar, 'Home'), AppColors.navActive);

      for (final tool in ['My gardens', 'Plant journal', 'Plant care']) {
        await tester.tap(growerTool(tool));
        await tester.pumpAndSettle();
        expect(pillFill(tester, MainNavBar, 'Home'), AppColors.navActive,
            reason: tool);
        expect(pillFill(tester, GrowerToolsBar, tool), AppColors.navActive);
      }

      await tester.tap(mainTab('Market'));
      await tester.pumpAndSettle();
      expect(pillFill(tester, MainNavBar, 'Home'), Colors.transparent);
      expect(pillFill(tester, MainNavBar, 'Market'), AppColors.navActive);
    });

    testWidgets('a pressed item gets the pale pressed fill', (tester) async {
      await tester.pumpWidget(shell());
      final gesture = await tester
          .startGesture(tester.getCenter(item(GrowerToolsBar, 'Plant care')));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
          pillFill(tester, GrowerToolsBar, 'Plant care'), AppColors.navPressed);
      expect(
          labelColor(tester, GrowerToolsBar, 'Plant care'), AppColors.forest);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(CarePage), findsOneWidget);
    });

    testWidgets('items are as wide as their label when they fit',
        (tester) async {
      tester.view.physicalSize = const Size(600, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(shell());

      for (final label in ['Home', 'Market', 'Forum', 'Explore']) {
        final text = find.descendant(
            of: item(MainNavBar, label), matching: find.text(label));
        expect(tester.getSize(item(MainNavBar, label)).width,
            tester.getSize(text).width + 2 * 18,
            reason: label);
      }
    });

    testWidgets('long labels get more room when the labels do not fit',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(shell());

      // The test font is too wide for full padding.
      double width(String label) =>
          tester.getSize(item(MainNavBar, label)).width;
      expect(width('Explore'), greaterThan(width('Home')));
      expect(width('Market'), greaterThan(width('Forum')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('labels shrink together instead of being cut off',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(shell());
      await tester.tap(growerTool('Plant journal'));
      await tester.pumpAndSettle();

      for (final bar in [MainNavBar, GrowerToolsBar]) {
        final labels = tester.renderObjectList<RenderParagraph>(find.descendant(
            of: find.byType(bar), matching: find.byType(RichText)));
        expect(labels.where((label) => label.didExceedMaxLines), isEmpty,
            reason: '$bar');
        expect(labels.map((label) => label.textScaler).toSet(), hasLength(1),
            reason: '$bar');
      }
    });
  });

  group('content behind the bars', () {
    Future<void> phone(WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(shell());
    }

    testWidgets('Home scrolls behind the bars and its end clears the fade',
        (tester) async {
      await phone(tester);
      expect(tester.getBottomLeft(find.byType(ListView)).dy, 667);

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      final lastTile = find.byType(HomeTile).last;
      final fadeTop = tester.getTopLeft(find.byType(GrowerToolsBar)).dy -
          BottomBars.fadeHeight;
      expect(tester.getBottomLeft(lastTile).dy, lessThanOrEqualTo(fadeTop));
    });

    testWidgets('the fade lets taps through to the page', (tester) async {
      await phone(tester);
      final tile = find.byType(HomeTile).last;
      final inFade = tester.getTopLeft(find.byType(GrowerToolsBar)).dy - 30;
      expect(tester.getCenter(tile).dy, greaterThan(inFade));
      final position =
          tester.state<ScrollableState>(find.byType(Scrollable)).position;
      position.jumpTo(position.pixels + tester.getCenter(tile).dy - inFade);
      await tester.pump();

      final point = tester.getCenter(tile);
      expect(point.dy, closeTo(inFade, 1));
      final hits = tester.hitTestOnBinding(point).path.map((e) => e.target);
      expect(hits, contains(tester.renderObject(tile)));
    });

    bool toolsHidden(WidgetTester tester) {
      Finder above(Type type) => find.ancestor(
          of: find.byType(GrowerToolsBar), matching: find.byType(type));
      final opacity = tester.widget<AnimatedOpacity>(above(AnimatedOpacity));
      final ignore = tester.widget<IgnorePointer>(above(IgnorePointer).first);
      expect(ignore.ignoring, opacity.opacity == 0);
      return opacity.opacity == 0;
    }

    double fadeTop(WidgetTester tester) {
      final paint = tester.widget<CustomPaint>(find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is BottomFadePainter));
      return (paint.painter! as BottomFadePainter).top;
    }

    testWidgets('scrolling hides the grower bar until the page stops',
        (tester) async {
      await phone(tester);
      final mainTop = tester.getTopLeft(find.byType(MainNavBar));
      expect(toolsHidden(tester), isFalse);

      final gesture =
          await tester.startGesture(tester.getCenter(find.byType(ListView)));
      await gesture.moveBy(const Offset(0, -40));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(toolsHidden(tester), isTrue);
      expect(fadeTop(tester), AppNavbar.toolsHeight + 8);
      expect(tester.getTopLeft(find.byType(MainNavBar)), mainTop);

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(toolsHidden(tester), isTrue);

      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(toolsHidden(tester), isFalse);
      expect(fadeTop(tester), 0);
      expect(tester.getTopLeft(find.byType(MainNavBar)), mainTop);
    });

    testWidgets('leaving the page while hidden leaves no timer behind',
        (tester) async {
      await phone(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pump();
      expect(toolsHidden(tester), isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('avatar menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byType(ProfileMenuButton));
      await tester.pumpAndSettle();
      expect(find.text('Log out'), findsOneWidget);
      expect(find.text('Grower and buyer'), findsOneWidget);
    }

    testWidgets('opens and closes with the X button', (tester) async {
      await tester.pumpWidget(shell());
      await openMenu(tester);

      // While open, the avatar's spot shows the dark close (X) button.
      final closeIcon = find.byWidgetPredicate(
          (w) => w is SvgIcon && w.asset == 'assets/icons/menu_close.svg');
      expect(closeIcon, findsOneWidget);
      expect(tester.getCenter(closeIcon),
          tester.getCenter(find.byType(ProfileMenuButton)));

      await tester.tap(closeIcon);
      await tester.pumpAndSettle();
      expect(closeIcon, findsNothing);
      expect(find.text('Log out'), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('closes when the dimmed area is tapped', (tester) async {
      await tester.pumpWidget(shell());
      await openMenu(tester);

      await tester.tapAt(const Offset(20, 400));
      await tester.pumpAndSettle();
      expect(find.text('Log out'), findsNothing);
    });

    testWidgets('Profile opens the profile page and Back returns',
        (tester) async {
      await tester.pumpWidget(shell());
      await openMenu(tester);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Log out'), findsNothing);
      expect(find.widgetWithText(AppBar, 'Profile'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('Log out closes the menu and explains it is not ready',
        (tester) async {
      await tester.pumpWidget(shell());
      await openMenu(tester);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Log out'), findsNothing);
      expect(find.text('Log out is not available yet.'), findsOneWidget);
    });
  });
}
