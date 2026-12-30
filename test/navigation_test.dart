import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/profile_page.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/explore/screens/explore_page.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_page.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/marketplace/forms.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/floating_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/home_tile.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// A grower who also buys, already logged in.
const growerSession = MarketSession('t', 'Muhamad Idris', true);

/// Answers /api/auth/me/ for [session] and every other request with a
/// catalog of [count] listings.
http.Client fakeServer(MarketSession? session, int count) =>
    MockClient((r) async => http.Response(
        jsonEncode(r.url.path == '/api/auth/me/'
            ? {
                'username': 'idris',
                'display_name': session?.name,
                'is_grower': session?.grower,
                'is_buyer': true,
              }
            : {
                'count': count,
                'page': 1,
                'pages': 1,
                'num_pages': 1,
                'results': [
                  for (var i = 1; i <= count; i++)
                    {
                      'id': 'h$i',
                      'title': 'Harvest $i',
                      'category': 'herbs',
                      'price_label': 'Rp8.000',
                      'price_unit_label': 'bunch',
                      'status_label': 'Available',
                      'city': 'Depok',
                      'area': 'Beji',
                    },
                ],
              }),
        200,
        headers: {'content-type': 'application/json'}));

/// A marketplace API with an empty catalog.
MarketApi fakeMarketApi({MarketSession? session = growerSession}) =>
    MarketApi(Uri.parse('https://example.test'), fakeServer(session, 0),
        session: session);

/// A marketplace API with [count] listings, enough to scroll Market.
MarketApi catalogApi(int count, {MarketSession? session = growerSession}) =>
    MarketApi(Uri.parse('https://example.test'), fakeServer(session, count),
        session: session);

/// The app with a logged-in grower, or a buyer when [isGrower] is false.
Widget shell({bool isGrower = true}) => MaterialApp(
    theme: appTheme(),
    home: AppShell(
        marketApi: fakeMarketApi(
            session: MarketSession('t', 'Muhamad Idris', isGrower))));

Finder mainTab(String label) =>
    find.descendant(of: find.byType(MainNavBar), matching: find.text(label));

Finder growerTool(String label) => find.descendant(
    of: find.byType(GrowerToolsBar), matching: find.text(label));

void main() {
  testWidgets('the logo sits on the left of the app bar', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyApp(marketApi: fakeMarketApi(session: null)));
    await tester.pumpAndSettle();
    final logo =
        find.descendant(of: find.byType(AppBar), matching: find.byType(Image));
    expect(tester.getTopLeft(logo).dx, 20);
    expect(tester.getSize(logo).height, 40);
  }, variant: TargetPlatformVariant.all());

  testWidgets('the bigger logo and Log in fit a 320 px phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyApp(marketApi: fakeMarketApi(session: null)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final logo = tester.getRect(
        find.descendant(of: find.byType(AppBar), matching: find.byType(Image)));
    final logIn = tester.getRect(find.widgetWithText(OutlinedButton, 'Log in'));
    expect(logo.right, lessThan(logIn.left));
  });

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
          home: AppShell(marketApi: fakeMarketApi())));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  group('bottom bars', () {
    Finder item(Type bar, String label) => find.descendant(
        of: find.byType(bar), matching: find.widgetWithText(NavBarItem, label));

    RenderObject pill(WidgetTester tester, Type bar, String label) =>
        tester.renderObject(find
            .descendant(of: item(bar, label), matching: find.byType(Material))
            .first);

    // The pale grey fill.
    PaintPattern grey() => paints..rect(color: AppColors.navPressed);

    Rect itemPill(WidgetTester tester, Type bar, String label) =>
        tester.getRect(find
            .descendant(of: item(bar, label), matching: find.byType(Material))
            .first);

    // The sliding pill behind the active item, or null while it is hidden.
    Rect? activePill(WidgetTester tester, Type bar) {
      final pill = find.descendant(
          of: find.byType(bar),
          matching: find.byWidgetPredicate(
              (w) => w is DecoratedBox && w.decoration is ShapeDecoration));
      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as ShapeDecoration;
      expect(decoration.color, AppColors.navActive);
      final fade = tester.widget<AnimatedOpacity>(find
          .ancestor(of: pill, matching: find.byType(AnimatedOpacity))
          .first);
      return fade.opacity == 0 ? null : tester.getRect(pill);
    }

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

      expect(activePill(tester, GrowerToolsBar),
          itemPill(tester, GrowerToolsBar, 'My gardens'));
      expect(
          labelColor(tester, GrowerToolsBar, 'My gardens'), AppColors.forest);
      expect(pill(tester, GrowerToolsBar, 'Plant care'), isNot(grey()));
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
      expect(activePill(tester, GrowerToolsBar), isNull);
      expect(
          activePill(tester, MainNavBar), itemPill(tester, MainNavBar, 'Home'));

      for (final tool in ['My gardens', 'Plant journal', 'Plant care']) {
        await tester.tap(growerTool(tool));
        await tester.pumpAndSettle();
        expect(activePill(tester, MainNavBar),
            itemPill(tester, MainNavBar, 'Home'),
            reason: tool);
        expect(activePill(tester, GrowerToolsBar),
            itemPill(tester, GrowerToolsBar, tool),
            reason: tool);
      }

      await tester.tap(mainTab('Market'));
      await tester.pumpAndSettle();
      expect(activePill(tester, MainNavBar),
          itemPill(tester, MainNavBar, 'Market'));
    });

    testWidgets('the pill slides to the tapped tab', (tester) async {
      await tester.pumpWidget(shell());
      final home = itemPill(tester, MainNavBar, 'Home');
      final market = itemPill(tester, MainNavBar, 'Market');

      await tester.tap(mainTab('Market'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final moving = activePill(tester, MainNavBar)!;
      expect(moving.left, greaterThan(home.left));
      expect(moving.left, lessThan(market.left));

      await tester.pumpAndSettle();
      expect(activePill(tester, MainNavBar), market);
    });

    testWidgets('the pill also slides between grower tools', (tester) async {
      await tester.pumpWidget(shell());
      await tester.tap(growerTool('My gardens'));
      await tester.pumpAndSettle();
      final gardens = itemPill(tester, GrowerToolsBar, 'My gardens');
      final care = itemPill(tester, GrowerToolsBar, 'Plant care');

      await tester.tap(growerTool('Plant care'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final moving = activePill(tester, GrowerToolsBar)!;
      expect(moving.left, greaterThan(gardens.left));
      expect(moving.left, lessThan(care.left));
      await tester.pumpAndSettle();
      expect(activePill(tester, GrowerToolsBar), care);
    });

    testWidgets('the first grower tool pill appears in place', (tester) async {
      await tester.pumpWidget(shell());
      await tester.tap(growerTool('Plant care'));
      await tester.pump();
      await tester.pump();
      expect(activePill(tester, GrowerToolsBar)!.left,
          itemPill(tester, GrowerToolsBar, 'Plant care').left);
      await tester.pumpAndSettle();
    });

    testWidgets('with animations off the pill moves at once', (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!),
          home: AppShell(marketApi: fakeMarketApi())));
      await tester.tap(mainTab('Forum'));
      await tester.pump();
      await tester.pump();
      expect(activePill(tester, MainNavBar),
          itemPill(tester, MainNavBar, 'Forum'));
      await tester.pumpAndSettle();
    });

    testWidgets('pressing or hovering an item shows no grey flash',
        (tester) async {
      await tester.pumpWidget(shell());
      const muted = AppColors.muted;
      final center = tester.getCenter(item(MainNavBar, 'Forum'));

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: center);
      // Long enough for any fill to fade in fully.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(pill(tester, MainNavBar, 'Forum'), isNot(grey()));
      expect(labelColor(tester, MainNavBar, 'Forum'), muted);
      await mouse.removePointer();

      final finger = await tester
          .startGesture(tester.getCenter(item(GrowerToolsBar, 'Plant care')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pill(tester, GrowerToolsBar, 'Plant care'), isNot(grey()));
      expect(labelColor(tester, GrowerToolsBar, 'Plant care'), muted);

      await finger.up();
      await tester.pumpAndSettle();
      expect(find.byType(CarePage), findsOneWidget);
    });

    testWidgets('keyboard focus still shows on an item', (tester) async {
      await tester.pumpWidget(shell());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      Focus.of(tester.element(growerTool('Plant care'))).requestFocus();
      await tester.pumpAndSettle();
      expect(pill(tester, GrowerToolsBar, 'Plant care'), grey());
      expect(pill(tester, GrowerToolsBar, 'My gardens'), isNot(grey()));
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

    testWidgets('the bars do not crash in a very narrow space', (tester) async {
      for (final bar in [
        MainNavBar(current: AppDestination.home, onSelect: (_) {}),
        GrowerToolsBar(current: AppDestination.gardens, onSelect: (_) {}),
      ]) {
        await tester.pumpWidget(MaterialApp(
            theme: appTheme(),
            home: Center(child: SizedBox(width: 40, child: bar))));
        expect(tester.takeException(), isNull, reason: '${bar.runtimeType}');
      }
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
      // Lets the user's details load.
      await tester.pumpAndSettle();
    }

    testWidgets('Home scrolls behind the bars and its end clears them',
        (tester) async {
      await phone(tester);
      expect(tester.getBottomLeft(find.byType(ListView)).dy, 667);

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      // Where the grower bar sits when shown.
      final toolsTop = tester.getTopLeft(find.byType(MainNavBar)).dy -
          8 -
          AppNavbar.toolsHeight;
      final lastTile = find.byType(HomeTile).last;
      expect(tester.getBottomLeft(lastTile).dy, lessThanOrEqualTo(toolsTop));
    });

    testWidgets('both bars let the page show through, the grower bar more',
        (tester) async {
      await phone(tester);
      Color fill(Type bar) => (tester
              .widget<Container>(find
                  .descendant(
                      of: find.byType(bar), matching: find.byType(Container))
                  .first)
              .decoration! as BoxDecoration)
          .color!;
      final page = appTheme().colorScheme.surfaceContainerLowest;
      expect(fill(MainNavBar), page.withAlpha(217));
      expect(fill(GrowerToolsBar), page.withAlpha(191));
    });

    testWidgets('the gap between the bars lets taps through to the page',
        (tester) async {
      await phone(tester);
      final tile = find.byType(HomeTile).last;
      final inGap = tester.getBottomLeft(find.byType(GrowerToolsBar)).dy + 4;
      expect(tester.getCenter(tile).dy, greaterThan(inGap));
      final position =
          tester.state<ScrollableState>(find.byType(Scrollable)).position;
      position.jumpTo(position.pixels + tester.getCenter(tile).dy - inGap);
      await tester.pump();

      final point = Offset(tester.getCenter(tile).dx, inGap);
      expect(tester.getCenter(tile).dy, closeTo(inGap, 1));
      final hits = tester.hitTestOnBinding(point).path.map((e) => e.target);
      expect(hits, contains(tester.renderObject(tile)));
    });

    bool barHidden(WidgetTester tester, Type bar) {
      Finder above(Type type) =>
          find.ancestor(of: find.byType(bar), matching: find.byType(type));
      final opacity =
          tester.widget<AnimatedOpacity>(above(AnimatedOpacity).first);
      final ignore = tester.widget<IgnorePointer>(above(IgnorePointer).first);
      expect(ignore.ignoring, opacity.opacity == 0);
      return opacity.opacity == 0;
    }

    testWidgets('scrolling down hides the grower bar until you scroll up',
        (tester) async {
      await phone(tester);
      final mainTop = tester.getTopLeft(find.byType(MainNavBar));
      expect(barHidden(tester, GrowerToolsBar), isFalse);

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(barHidden(tester, GrowerToolsBar), isTrue);
      expect(barHidden(tester, MainNavBar), isFalse);
      expect(tester.getTopLeft(find.byType(MainNavBar)), mainTop);

      await tester.drag(find.byType(ListView), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isFalse);
      expect(tester.getTopLeft(find.byType(MainNavBar)), mainTop);
    });

    testWidgets('only a scroll of more than a few pixels toggles the bar',
        (tester) async {
      await phone(tester);
      final position =
          tester.state<ScrollableState>(find.byType(Scrollable)).position;
      Future<bool> scrollTo(double pixels) async {
        position.jumpTo(pixels);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        return barHidden(tester, GrowerToolsBar);
      }

      expect(await scrollTo(8), isFalse);
      expect(await scrollTo(100), isTrue);
      expect(await scrollTo(92), isTrue);
      expect(await scrollTo(80), isFalse);
      expect(await scrollTo(90), isFalse);
      expect(await scrollTo(200), isTrue);
      expect(await scrollTo(0), isFalse);
    });

    testWidgets('without the grower bar, the main bar hides the same way',
        (tester) async {
      // Wide enough for Market's cards in the wide test font.
      tester.view.physicalSize = const Size(800, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(), home: AppShell(marketApi: catalogApi(20))));
      await tester.tap(mainTab('Market'));
      await tester.pumpAndSettle();
      expect(find.byType(GrowerToolsBar), findsNothing);
      expect(barHidden(tester, MainNavBar), isFalse);

      await tester.drag(find.byType(MarketScreen), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(barHidden(tester, MainNavBar), isTrue);

      await tester.drag(find.byType(MarketScreen), const Offset(0, 40));
      await tester.pumpAndSettle();
      expect(barHidden(tester, MainNavBar), isFalse);
    });

    testWidgets('on an iPhone, bouncing past the end does not keep it hidden',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await phone(tester);
      // One quick swipe that runs past the end of the page.
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isTrue);

      await tester.timedDrag(find.byType(ListView), const Offset(0, 40),
          const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isFalse);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a mouse wheel and small trackpad steps work too',
        (tester) async {
      await phone(tester);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      final at = tester.getCenter(find.byType(ListView));
      await tester.sendEventToBinding(mouse.hover(at));
      Future<void> wheel(double dy, {int times = 1}) async {
        for (var i = 0; i < times; i++) {
          await tester.sendEventToBinding(mouse.scroll(Offset(0, dy)));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pumpAndSettle();
      }

      await wheel(100);
      expect(barHidden(tester, GrowerToolsBar), isTrue);
      await wheel(-100);
      expect(barHidden(tester, GrowerToolsBar), isFalse);
      // A trackpad in a browser sends many steps of a few pixels.
      await wheel(4, times: 10);
      expect(barHidden(tester, GrowerToolsBar), isTrue);
      await wheel(-4, times: 5);
      expect(barHidden(tester, GrowerToolsBar), isFalse);
    });

    testWidgets('a page that becomes too short to scroll shows the bar',
        (tester) async {
      await phone(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isTrue);

      // The window grows until the whole page fits.
      tester.view.physicalSize = const Size(375, 4000);
      await tester.pumpAndSettle();
      final position =
          tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(position.maxScrollExtent, 0);
      expect(barHidden(tester, GrowerToolsBar), isFalse);
    });

    testWidgets('opening another page shows the bars again', (tester) async {
      await phone(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isTrue);

      await tester.tap(mainTab('Forum'));
      await tester.pumpAndSettle();
      expect(barHidden(tester, MainNavBar), isFalse);
      await tester.tap(mainTab('Home'));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isFalse);
    });

    testWidgets('coming back from the profile page shows the bars again',
        (tester) async {
      await phone(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isTrue);

      await tester.tap(find.byType(ProfileMenuButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isFalse);
    });

    for (final gestureBar in [0.0, 34.0]) {
      testWidgets(
          'a grower\'s Post a harvest sits above the bars and takes a tap '
          '(gesture bar $gestureBar)', (tester) async {
        // Wide enough for the Market header in the test font.
        tester.view.physicalSize = const Size(480, 844);
        tester.view.devicePixelRatio = 1;
        tester.view.padding = FakeViewPadding(bottom: gestureBar);
        tester.view.viewPadding = FakeViewPadding(bottom: gestureBar);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
            theme: appTheme(), home: AppShell(marketApi: catalogApi(12))));
        await tester.pumpAndSettle();
        await tester.tap(mainTab('Market'));
        await tester.pumpAndSettle();

        final button = find.byType(FloatingActionButton);
        final bar = tester.getRect(find.byType(MainNavBar));
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(bar.top - 8));
        expect(button.hitTestable(), findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(EditHarvest), findsOneWidget);
      });
    }

    testWidgets('with a screen reader the bars never hide', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
              child: child!),
          home: AppShell(marketApi: fakeMarketApi())));
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(barHidden(tester, GrowerToolsBar), isFalse);
    });
  });

  group('avatar menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      // Lets the user's details load.
      await tester.pumpAndSettle();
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
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Your profile'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('Log out closes the menu and returns to visitor on Home',
        (tester) async {
      await tester.pumpWidget(shell());
      await tester.tap(mainTab('Forum'));
      await tester.pumpAndSettle();
      await openMenu(tester);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Log out'), findsNothing);
      expect(find.byType(ProfileMenuButton), findsNothing);
      expect(find.widgetWithText(OutlinedButton, 'Log in'), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
    });
  });
}
