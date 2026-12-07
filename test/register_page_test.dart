import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// A server where only the username "taken" is in use.
class FakeServer {
  final paths = <String>[];
  Map<String, dynamic>? registered;

  MarketApi api() =>
      MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
        paths.add(r.url.path);
        switch (r.url.path) {
          case '/api/auth/register/':
            final body = jsonDecode(r.body) as Map<String, dynamic>;
            if (body['username'] == 'taken') {
              return reply({
                'errors': {
                  'username': ['A user with that username already exists.'],
                  '__all__': ['Something else went wrong.'],
                }
              }, 400);
            }
            registered = body;
            return reply({'username': body['username']}, 201);
          case '/api/auth/login/':
            final body = jsonDecode(r.body) as Map;
            return reply({
              'token': 'tok',
              'username': body['username'],
              'display_name': registered?['display_name'] ?? 'Ayu Lestari',
              'is_grower': registered?['is_grower'] ?? true,
              'is_buyer': registered?['is_buyer'] ?? true,
            });
          case '/api/auth/me/':
            return reply({
              'username': 'ayu',
              'display_name': registered?['display_name'],
              'is_grower': registered?['is_grower'],
              'is_buyer': registered?['is_buyer'],
            });
          default:
            return reply({'count': 0, 'page': 1, 'pages': 1, 'results': []});
        }
      }));
}

Finder field(String label) => find.descendant(
    of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

Finder role(String title) => find.widgetWithText(RoleCard, title);

bool ticked(WidgetTester tester, String title) =>
    tester.widget<RoleCard>(role(title)).selected;

/// A phone tall enough for the whole form.
void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpPage(WidgetTester tester, MarketApi api,
    {bool grower = false, bool buyer = false}) {
  if (tester.platformDispatcher.textScaleFactor == 1) tallPhone(tester);
  return tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: RegisterPage(api: api, grower: grower, buyer: buyer),
  ));
}

/// The list builds only what is on screen, so scroll to [finder] first.
Future<void> reach(WidgetTester tester, Finder finder) =>
    tester.scrollUntilVisible(finder, 150,
        // The page list, not a text field's own sideways scroller.
        scrollable: find
            .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down)
            .last);

Future<void> fillIn(WidgetTester tester, {String username = 'ayu'}) async {
  for (final (label, text) in [
    ('Display name', 'Ayu Lestari'),
    ('Username', username),
    ('Password', 'garden123'),
    ('Confirm password', 'garden123'),
  ]) {
    await reach(tester, field(label));
    await tester.enterText(field(label), text);
  }
}

Future<void> submit(WidgetTester tester) async {
  final button = find.widgetWithText(AppButton, 'Create account');
  await reach(tester, button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a successful register ends logged in', (tester) async {
    tallPhone(tester);
    final server = FakeServer();
    await tester.pumpWidget(MyApp(marketApi: server.api()));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsOneWidget);

    await tester.tap(role('I buy local produce'));
    await fillIn(tester);
    await submit(tester);

    expect(server.registered, {
      'display_name': 'Ayu Lestari',
      'username': 'ayu',
      'password1': 'garden123',
      'password2': 'garden123',
      'is_grower': false,
      'is_buyer': true,
    });
    // Both pages close and the shell shows the new member.
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(ProfileMenuButton), findsOneWidget);
    expect(find.text('Ayu Lestari.'), findsOneWidget);
    expect(find.textContaining('· Buyer'), findsOneWidget);
  });

  testWidgets('without a role nothing is sent', (tester) async {
    final server = FakeServer();
    await pumpPage(tester, server.api());
    expect(find.text('Pick one or both.'), findsOneWidget);
    await fillIn(tester);
    await submit(tester);

    expect(find.text('Pick at least one role: growing, buying, or both.'),
        findsOneWidget);
    expect(find.text('Pick one or both.'), findsNothing);
    expect(server.paths, isEmpty);
  });

  testWidgets('empty fields are marked', (tester) async {
    final server = FakeServer();
    await pumpPage(tester, server.api(), grower: true);
    await submit(tester);
    expect(find.text('This field is required.'), findsNWidgets(4));
    expect(server.paths, isEmpty);
  });

  testWidgets('server errors show under their field and in the alert',
      (tester) async {
    final server = FakeServer();
    final api = server.api();
    await pumpPage(tester, api, grower: true);
    await fillIn(tester, username: 'taken');
    await submit(tester);

    expect(
        find.text('A user with that username already exists.'), findsOneWidget);
    expect(find.widgetWithText(AppAlert, 'Something else went wrong.'),
        findsOneWidget);
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(api.session, isNull);
  });

  testWidgets('roles chosen before opening are ticked', (tester) async {
    await pumpPage(tester, FakeServer().api(), grower: true);
    expect(ticked(tester, 'I grow food'), isTrue);
    expect(ticked(tester, 'I buy local produce'), isFalse);

    await tester.tap(role('I buy local produce'));
    await tester.pump();
    expect(ticked(tester, 'I buy local produce'), isTrue);
  });

  testWidgets('Log in from the register page closes both once done',
      (tester) async {
    final server = FakeServer();
    final api = server.api();
    final results = <bool?>[];
    tallPhone(tester);
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => results.add(await Navigator.of(context)
              .push<bool>(
                  MaterialPageRoute(builder: (_) => RegisterPage(api: api)))),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final logIn = find.widgetWithText(TextButton, 'Log in');
    await reach(tester, logIn);
    await tester.tap(logIn);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(RegisterPage), findsNothing);
    expect(results, [true]);
    expect(api.session?.token, 'tok');
  });

  testWidgets('no layout errors at 200% text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpPage(tester, FakeServer().api());
    await submit(tester);
    expect(tester.takeException(), isNull);
  });
}
