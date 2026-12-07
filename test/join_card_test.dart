import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// A fake server where sign-up and log in work for anyone; the roles sent
/// on sign-up are kept in [registered].
MarketApi fakeApi(List<Map<String, Object?>> registered) {
  Map<String, Object?>? user;
  return MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
    switch (r.url.path) {
      case '/api/auth/register/':
        final body = (jsonDecode(r.body) as Map).cast<String, Object?>();
        registered.add(body);
        user = {
          'username': body['username'],
          'display_name': body['display_name'],
          'is_grower': body['is_grower'],
          'is_buyer': body['is_buyer'],
        };
        return reply(user!, 201);
      case '/api/auth/login/':
        return reply({'token': 'tok', ...?user});
      case '/api/auth/me/':
        return reply(user ?? {});
      default:
        return reply({'count': 0, 'page': 1, 'pages': 1, 'results': []});
    }
  }));
}

Future<void> pumpVisitorHome(WidgetTester tester, MarketApi api) async {
  tester.view.physicalSize = const Size(390, 2800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MaterialApp(theme: appTheme(), home: AppShell(marketApi: api)));
  await tester.pumpAndSettle();
}

Finder roleCard(String title) => find.widgetWithText(RoleCard, title).first;

Finder joinRole(String title) => find.descendant(
    of: find.byType(JoinCard), matching: find.widgetWithText(RoleCard, title));

Finder get createAccount => find.descendant(
    of: find.byType(JoinCard),
    matching: find.widgetWithText(AppButton, 'Create account'));

/// The roles ticked on the open sign-up page.
(bool, bool) registerRoles(WidgetTester tester) => (
      tester.widget<RoleCard>(roleCard('I grow food')).selected,
      tester.widget<RoleCard>(roleCard('I buy local produce')).selected,
    );

void main() {
  testWidgets('the card starts with "I grow food" ticked', (tester) async {
    await pumpVisitorHome(tester, fakeApi([]));
    expect(find.text('Start with one role.\nAdd the other any time.'),
        findsOneWidget);
    expect(tester.widget<RoleCard>(joinRole('I grow food')).selected, isTrue);
    expect(tester.widget<RoleCard>(joinRole('I buy local produce')).selected,
        isFalse);
  });

  for (final (name, taps, roles) in [
    ('as it starts', <String>[], (true, false)),
    ('with both ticked', ['I buy local produce'], (true, true)),
    ('with only buying', ['I buy local produce', 'I grow food'], (false, true)),
    ('with neither', ['I grow food'], (false, false)),
  ]) {
    testWidgets('Create account carries the roles $name', (tester) async {
      await pumpVisitorHome(tester, fakeApi([]));
      for (final title in taps) {
        await tester.tap(joinRole(title));
        await tester.pump();
      }
      await tester.tap(createAccount);
      await tester.pumpAndSettle();

      expect(find.byType(RegisterPage), findsOneWidget);
      expect(registerRoles(tester), roles);
    });
  }

  testWidgets('signing up from the card lands on the greeting', (tester) async {
    final registered = <Map<String, Object?>>[];
    final api = fakeApi(registered);
    await pumpVisitorHome(tester, api);
    await tester.tap(joinRole('I buy local produce'));
    await tester.pump();
    await tester.tap(createAccount);
    await tester.pumpAndSettle();

    Finder field(String label) => find.descendant(
        of: find.widgetWithText(AppField, label),
        matching: find.byType(TextField));
    await tester.enterText(field('Display name'), 'Ayu Lestari');
    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.enterText(field('Confirm password'), 'garden123');
    await tester.tap(find.widgetWithText(AppButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(registered.single['is_grower'], isTrue);
    expect(registered.single['is_buyer'], isTrue);
    expect(find.byType(RegisterPage), findsNothing);
    expect(api.session?.token, 'tok');
    expect(find.text('Ayu Lestari.'), findsOneWidget);
    expect(find.byType(JoinCard), findsNothing);
    expect(find.byType(HomeHero), findsNothing);
  });
}
