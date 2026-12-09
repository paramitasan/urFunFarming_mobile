import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/marketplace/listing_detail.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/visitor_notice.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// A fake server with one account, ayu / garden123, who grows when [grower].
class FakeServer {
  FakeServer(
      {this.grower = true, this.meStatus = 200, this.logoutFails = false});

  bool grower;
  int meStatus;
  final bool logoutFails;
  final paths = <String>[];

  /// Turns down every token, as when it expired.
  bool revoked = false;

  /// Listings in the catalog.
  int listings = 0;

  /// When set, the log in reply waits for it.
  Completer<void>? loginGate;

  Map<String, Object> harvest(int i) => {
        'id': 'h$i',
        'title': 'Harvest $i',
        'description': 'Rooftop harvest',
        'category': 'herbs',
        'quantity_label': '5 bunches',
        'price_label': 'Rp8.000',
        'price_unit_label': 'bunch',
        'status_label': 'Available',
        'city': 'Depok',
        'area': 'Beji',
        'available_from': '2026-12-01',
        'grower_name': 'Ayu Lestari',
      };

  Map<String, Object> get user => {
        'username': 'ayu',
        'display_name': 'Ayu Lestari',
        'is_grower': grower,
        'is_buyer': true,
      };

  MarketApi api(
          {MarketSession? session, void Function(http.Request)? onRequest}) =>
      MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
        paths.add(r.url.path);
        onRequest?.call(r);
        if (revoked && r.headers.containsKey('Authorization')) {
          return reply({'detail': 'Invalid token.'}, 401);
        }
        switch (r.url.path) {
          case '/api/auth/logout/':
            if (logoutFails) throw http.ClientException('offline');
            return http.Response('', 204);
          case '/api/auth/login/':
            await loginGate?.future;
            final body = jsonDecode(r.body) as Map;
            return body['password'] == 'garden123'
                ? reply({'token': 'tok', ...user})
                : reply({
                    'errors': {
                      '__all__': [
                        'Please enter a correct username and password.'
                      ]
                    }
                  }, 400);
          case '/api/auth/profile/' when r.method == 'POST':
            grower = (jsonDecode(r.body) as Map)['is_grower'] == true;
            return reply(user);
          case '/api/auth/profile/':
            return reply(user);
          case '/api/auth/delete/':
            return http.Response('', 204);
          case '/api/auth/me/':
            return meStatus == 200
                ? reply(user)
                : reply({'detail': 'Invalid token.'}, meStatus);
          case '/api/marketplace/listings/h1/':
            return reply(harvest(1));
          default:
            return reply({
              'count': listings,
              'page': 1,
              'pages': 1,
              'num_pages': 1,
              'results': [for (var i = 1; i <= listings; i++) harvest(i)],
            });
        }
      }), session: session);
}

Finder get logIn => find.widgetWithText(OutlinedButton, 'Log in');

Finder field(String label) => find.descendant(
    of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

Future<void> signIn(WidgetTester tester) async {
  await tester.tap(logIn);
  await tester.pumpAndSettle();
  expect(find.byType(LoginPage), findsOneWidget);
  await tester.enterText(field('Username'), 'ayu');
  await tester.enterText(field('Password'), 'garden123');
  await tester.tap(find.widgetWithText(AppButton, 'Log in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the app starts as a visitor', (tester) async {
    final server = FakeServer();
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();

    expect(logIn, findsOneWidget);
    expect(find.byType(ProfileMenuButton), findsNothing);
    // No grower tools and no greeting, as on the website.
    expect(find.byType(GrowerToolsBar), findsNothing);
    expect(find.textContaining('Good '), findsNothing);
    expect(server.paths, isNot(contains('/api/auth/me/')));
  });

  testWidgets('after signing in the avatar and greeting appear',
      (tester) async {
    final server = FakeServer();
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();
    await signIn(tester);

    expect(find.byType(LoginPage), findsNothing);
    expect(logIn, findsNothing);
    expect(
        find.descendant(
            of: find.byType(ProfileMenuButton), matching: find.text('AL')),
        findsOneWidget);
    expect(find.text('Ayu Lestari.'), findsOneWidget);
    expect(find.textContaining('· Grower and buyer'), findsOneWidget);
    expect(server.paths, contains('/api/auth/me/'));

    await tester.tap(find.byType(ProfileMenuButton));
    await tester.pumpAndSettle();
    expect(find.text('Grower and buyer'), findsOneWidget);
  });

  testWidgets('a buyer who does not grow gets no grower tools', (tester) async {
    final server = FakeServer(grower: false);
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();
    expect(find.byType(GrowerToolsBar), findsNothing);

    await signIn(tester);
    expect(find.byType(GrowerToolsBar), findsNothing);
    expect(find.text('Growing tools'), findsNothing);
    expect(find.textContaining('· Buyer'), findsOneWidget);
  });

  testWidgets('a sign-in inside the Market tab shows once you leave it',
      (tester) async {
    final server = FakeServer();
    final api = server.api();
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Market')));
    await tester.pumpAndSettle();

    // What the marketplace's own sign-in leaves behind.
    await api.login('ayu', 'garden123');
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileMenuButton), findsOneWidget);
    expect(find.text('Ayu Lestari.'), findsOneWidget);
  });

  testWidgets('a saved token the server rejects falls back to visitor',
      (tester) async {
    final server = FakeServer(meStatus: 401);
    await tester.pumpWidget(MyApp(
        marketApi: server.api(
            session: const MarketSession('old', 'Ayu Lestari', true))));
    await tester.pumpAndSettle();

    expect(logIn, findsOneWidget);
    expect(find.byType(ProfileMenuButton), findsNothing);
  });

  testWidgets('an expired token found by Home returns the app to visitor',
      (tester) async {
    final server = FakeServer();
    final api =
        server.api(session: const MarketSession('tok', 'Ayu Lestari', true));
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileMenuButton), findsOneWidget);

    server.revoked = true;
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Forum')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Home')));
    await tester.pumpAndSettle();

    expect(api.session, isNull);
    expect(logIn, findsOneWidget);
    expect(find.byType(ProfileMenuButton), findsNothing);
    expect(find.byType(HomeHero), findsOneWidget);
    expect(find.textContaining('Good '), findsNothing);
  });

  testWidgets('a sign-in on a listing opened from Home shows on return',
      (tester) async {
    // Tall enough to build the listings below How it works.
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeServer()..listings = 1;
    final api = server.api();
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View listing'));
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetail), findsOneWidget);

    // What the listing page's own sign-in leaves behind.
    await api.login('ayu', 'garden123');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(logIn, findsNothing);
    expect(
        find.descendant(
            of: find.byType(ProfileMenuButton), matching: find.text('AL')),
        findsOneWidget);
    expect(find.text('Ayu Lestari.'), findsOneWidget);
    expect(find.textContaining('· Grower and buyer'), findsOneWidget);
    expect(find.byType(GrowerToolsBar), findsOneWidget);
  });

  testWidgets('leaving the log in page before the reply still shows the user',
      (tester) async {
    final server = FakeServer()..loginGate = Completer<void>();
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();
    await tester.tap(logIn);
    await tester.pumpAndSettle();
    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(logIn, findsOneWidget);

    server.loginGate!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(logIn, findsNothing);
    expect(find.text('Ayu Lestari.'), findsOneWidget);
  });

  testWidgets('roles that failed to load are tried again on the next page',
      (tester) async {
    final server = FakeServer(meStatus: 500);
    await tester.pumpWidget(MyApp(
        marketApi: server.api(
            session: const MarketSession('tok', 'Ayu Lestari', true))));
    await tester.pumpAndSettle();
    // The session's name is enough to greet; the roles are not known yet.
    expect(find.text('Ayu Lestari.'), findsOneWidget);
    expect(find.textContaining('· Grower'), findsNothing);
    expect(server.paths.where((p) => p == '/api/auth/me/'), hasLength(1));

    server.meStatus = 200;
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Forum')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.textContaining('· Grower and buyer'), findsOneWidget);
    expect(server.paths.where((p) => p == '/api/auth/me/'), hasLength(2));
  });

  testWidgets('Log out tells the server and returns to visitor on Home',
      (tester) async {
    final server = FakeServer();
    final requests = <http.Request>[];
    final api = server.api(onRequest: requests.add);
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Forum')));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ProfileMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    final logout =
        requests.singleWhere((r) => r.url.path == '/api/auth/logout/');
    expect(logout.method, 'POST');
    expect(logout.headers['Authorization'], 'Token tok');
    expect(api.session, isNull);
    expect(logIn, findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.textContaining('Good '), findsNothing);
  });

  testWidgets('a grower whose session ends on My gardens goes back to Home',
      (tester) async {
    final server = FakeServer();
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.descendant(
        of: find.byType(GrowerToolsBar), matching: find.text('My gardens')));
    await tester.pumpAndSettle();
    expect(find.byType(GardensPage), findsOneWidget);

    // The profile page finds the token expired; back in the shell the user
    // is a visitor, who cannot open My gardens.
    server.revoked = true;
    await tester.tap(find.byType(ProfileMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(logIn, findsOneWidget);
    expect(find.byType(GardensPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(GrowerToolsBar), findsNothing);
  });

  // On a tall screen, so the whole profile form is built.
  Future<void> openProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ProfileMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('a grower who stops growing loses the tools on return',
      (tester) async {
    final server = FakeServer();
    final api = server.api();
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.byType(GrowerToolsBar), findsOneWidget);

    await openProfile(tester);
    await tester.tap(find.text('I grow food'));
    await tester.tap(find.widgetWithText(AppButton, 'Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(server.grower, isFalse);
    expect(api.session?.grower, isFalse);
    expect(find.byType(GrowerToolsBar), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('deleting the account returns to visitor on Home',
      (tester) async {
    final server = FakeServer();
    final api = server.api();
    await tester.pumpWidget(MyApp(marketApi: api));
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.descendant(
        of: find.byType(MainNavBar), matching: find.text('Forum')));
    await tester.pumpAndSettle();

    await openProfile(tester);
    await tester.ensureVisible(find.text('Delete account…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account…'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Type your password to confirm'), 'garden123');
    await tester.tap(find.text('Delete my account'));
    await tester.pumpAndSettle();

    expect(server.paths, contains('/api/auth/delete/'));
    expect(api.session, isNull);
    expect(logIn, findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Your account was deleted.'), findsOneWidget);
  });

  testWidgets('Log out still works when the server cannot be reached',
      (tester) async {
    final server = FakeServer(logoutFails: true);
    await tester.pumpWidget(MyApp(
        marketApi: server.api(
            session: const MarketSession('tok', 'Ayu Lestari', true))));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ProfileMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(logIn, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a visitor sees the view-only chip outside Home and Market',
      (tester) async {
    await tester.pumpWidget(MyApp(marketApi: FakeServer().api()));
    await tester.pumpAndSettle();
    Future<void> open(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    expect(find.byType(VisitorNotice), findsNothing, reason: 'Home');
    for (final page in ['Forum', 'Explore']) {
      await open(page);
      expect(find.text('Browsing as a visitor · view only'), findsOneWidget,
          reason: page);
    }
    await open('Market');
    expect(find.byType(VisitorNotice), findsNothing, reason: 'Market');
  });

  testWidgets('a logged-in user never sees the chip', (tester) async {
    await tester.pumpWidget(MyApp(
        marketApi: FakeServer()
            .api(session: const MarketSession('tok', 'Ayu Lestari', true))));
    await tester.pumpAndSettle();
    for (final page in ['Plant care', 'Forum', 'Explore']) {
      await tester.tap(find.text(page).last);
      await tester.pumpAndSettle();
      expect(find.byType(VisitorNotice), findsNothing, reason: page);
    }
  });
}
