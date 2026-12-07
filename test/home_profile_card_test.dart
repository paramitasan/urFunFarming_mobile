import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/screens/home_profile_card.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';

const grower = AuthUser(
    username: 'ayu',
    displayName: 'Ayu Lestari',
    isGrower: true,
    isBuyer: false);

/// A server whose GET /api/auth/profile/ answers [profile] with [status].
MarketApi profileApi(Map<String, Object?> profile,
        {int status = 200, List<http.Request>? seen}) =>
    MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      seen?.add(r);
      if (r.url.path != '/api/auth/profile/') {
        return http.Response(
            jsonEncode({'count': 0, 'page': 1, 'pages': 1, 'results': []}),
            200);
      }
      return http.Response(jsonEncode(profile), status,
          headers: {'content-type': 'application/json'});
    }), session: const MarketSession('tok', 'Ayu Lestari', true));

Future<void> pumpCard(WidgetTester tester,
    {AuthUser user = grower,
    MarketApi? api,
    VoidCallback? onOpenProfile,
    VoidCallback? onSessionCheck}) async {
  await tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: Scaffold(
      // Scrolls, as Home does.
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: HomeProfileCard(
          user: user,
          api: api,
          onOpenProfile: onOpenProfile ?? () {},
          onSessionCheck: onSessionCheck,
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a grower sees their name, roles and + Add buyer',
      (tester) async {
    var opened = 0;
    await pumpCard(tester, onOpenProfile: () => opened++);

    expect(find.text('Ayu Lestari · @ayu'), findsOneWidget);
    expect(find.text('Grower'), findsNWidgets(2)); // The details and the chip.
    expect(find.text('AL'), findsOneWidget);
    expect(find.text('+ Add grower'), findsNothing);

    final add = find.text('+ Add buyer');
    expect(add, findsOneWidget);
    // The tap area is 44 px high, not only the 31 px chip.
    final area = find.ancestor(of: add, matching: find.byType(InkWell));
    expect(tester.getSize(area).height, 44);
    await tester.tap(area);
    expect(opened, 1);
  });

  testWidgets('a buyer gets + Add grower first', (tester) async {
    await pumpCard(tester,
        user: const AuthUser(
            username: 'b',
            displayName: 'Budi',
            isGrower: false,
            isBuyer: true));
    final add = tester.getCenter(find.text('+ Add grower'));
    final buyer = tester.getCenter(
        find.descendant(of: find.byType(Wrap), matching: find.text('Buyer')));
    expect(add.dx, lessThan(buyer.dx));
    // One row, as in Figma.
    expect(add.dy, buyer.dy);
    expect(find.text('BU'), findsOneWidget);
  });

  testWidgets('both roles leave nothing to add', (tester) async {
    await pumpCard(tester,
        user: const AuthUser(
            username: 'ayu',
            displayName: 'Ayu Lestari',
            isGrower: true,
            isBuyer: true));
    expect(find.textContaining('+ Add'), findsNothing);
    expect(find.text('Grower and buyer'), findsOneWidget);
  });

  testWidgets('the profile adds the area and, once sent, the join date',
      (tester) async {
    final seen = <http.Request>[];
    await pumpCard(tester,
        api: profileApi({
          'username': 'ayu',
          'display_name': 'Ayu Lestari',
          'is_grower': true,
          'is_buyer': false,
          'area': 'Tebet',
          'city': 'Jakarta Selatan',
          'date_joined': '2026-10-04T08:00:00Z',
        }, seen: seen));
    expect(seen.single.headers['Authorization'], 'Token tok');
    expect(find.text('Grower · Tebet, Jakarta Selatan · Member since Oct 2026'),
        findsOneWidget);
  });

  testWidgets('without date_joined there is no Member since', (tester) async {
    await pumpCard(tester,
        api: profileApi({
          'username': 'ayu',
          'display_name': 'Ayu Lestari',
          'is_grower': true,
          'is_buyer': false,
        }));
    expect(find.text('Grower'), findsNWidgets(2));
    expect(find.textContaining('Member since'), findsNothing);
  });

  testWidgets('a failed load keeps what the shell knows and says so',
      (tester) async {
    var checks = 0;
    final api = profileApi({'detail': 'Invalid token.'}, status: 401);
    await pumpCard(tester, api: api, onSessionCheck: () => checks++);
    expect(find.text('Ayu Lestari · @ayu'), findsOneWidget);
    expect(checks, 1);
    expect(api.session, isNull);
  });

  testWidgets('no layout errors at 200% text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpCard(tester,
        user: const AuthUser(
            username: 'muhamad_idris_k',
            displayName: 'Muhamad Idris Kamal',
            isGrower: false,
            isBuyer: false));
    expect(tester.takeException(), isNull);
  });

  group('Home', () {
    Future<void> pumpHome(WidgetTester tester, {String? userName}) async {
      tester.view.physicalSize = const Size(390, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: HomePage(
            isGrower: true,
            onOpen: (_) {},
            userName: userName,
            user: userName == null ? null : grower,
            marketApi: profileApi({}),
            today: DateTime(2026, 12, 7, 9),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('logged in, the card takes the listings\' place',
        (tester) async {
      await pumpHome(tester, userName: 'Ayu Lestari');
      expect(find.byType(HomeProfileCard), findsOneWidget);
      expect(find.text('Fresh from nearby rooftops'), findsNothing);
    });

    testWidgets('a visitor still gets the listings, not the card',
        (tester) async {
      await pumpHome(tester);
      expect(find.byType(HomeProfileCard), findsNothing);
      expect(find.text('Fresh from nearby rooftops'), findsOneWidget);
    });
  });

  test('initials follow the website', () {
    expect(initialsOf('Muhamad Idris'), 'MI');
    expect(initialsOf('  idris  '), 'ID');
    expect(initialsOf('lalali'), 'LA');
    expect(initialsOf('A'), 'A');
    expect(initialsOf(''), '');
  });

  test('the join date reads as month and year', () {
    expect(monthYear(DateTime(2026, 10, 4)), 'Oct 2026');
    expect(monthYear(DateTime(2027, 1, 31)), 'Jan 2027');
  });
}
