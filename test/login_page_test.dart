import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';

const wrongLogin =
    "That username and password don't match. Check them and try again.";

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// The real server's answers for ayu / garden123.
Future<http.Response> server(http.Request r) async {
  final body = jsonDecode(r.body) as Map;
  return body['username'] == 'ayu' && body['password'] == 'garden123'
      ? reply({
          'token': 'tok',
          'username': 'ayu',
          'display_name': 'Ayu Lestari',
          'is_grower': true,
          'is_buyer': true,
        })
      : reply({
          'errors': {
            '__all__': [wrongLogin]
          }
        }, 400);
}

Finder field(String label) => find.descendant(
    of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

Finder get logInButton => find.widgetWithText(AppButton, 'Log in');

/// Opens the page from a button, so popping it can be seen.
Future<List<bool?>> openLogin(WidgetTester tester, MarketApi api) async {
  final results = <bool?>[];
  await tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () async => results.add(await Navigator.of(context)
            .push<bool>(
                MaterialPageRoute(builder: (_) => LoginPage(api: api)))),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return results;
}

MarketApi apiWith(Future<http.Response> Function(http.Request) handler) =>
    MarketApi(Uri.parse('https://example.test'), MockClient(handler));

void main() {
  testWidgets('a wrong password shows the server error', (tester) async {
    final api = apiWith(server);
    final results = await openLogin(tester, api);
    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'wrong');
    await tester.tap(logInButton);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppAlert, wrongLogin), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(api.session, isNull);
    expect(results, isEmpty);
  });

  for (final (name, body) in [
    ('no token', {'username': 'ayu'}),
    ('no name', {'token': 'tok', 'username': null, 'display_name': null}),
  ]) {
    testWidgets('a reply with $name shows an error and keeps the form usable',
        (tester) async {
      final api = apiWith((r) async => reply(body));
      final results = await openLogin(tester, api);
      await tester.enterText(field('Username'), 'ayu');
      await tester.enterText(field('Password'), 'garden123');
      await tester.tap(logInButton);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
          find.widgetWithText(
              AppAlert, 'The server sent an unexpected reply. Try again.'),
          findsOneWidget);
      expect(tester.widget<AppButton>(logInButton).onPressed, isNotNull);
      expect(api.session, isNull);
      expect(results, isEmpty);
    });
  }

  testWidgets('too many tries says to wait a minute', (tester) async {
    final api = apiWith((r) async => reply(
        {'detail': 'Request was throttled. Expected available in 42 seconds.'},
        429));
    await openLogin(tester, api);
    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.tap(logInButton);
    await tester.pumpAndSettle();

    expect(
        find.widgetWithText(
            AppAlert, 'Too many attempts. Wait a minute and try again.'),
        findsOneWidget);
    expect(tester.widget<AppButton>(logInButton).onPressed, isNotNull);
    expect(api.session, isNull);
  });

  testWidgets('empty fields are marked and nothing is sent', (tester) async {
    var calls = 0;
    await openLogin(tester, apiWith((r) async {
      calls++;
      return server(r);
    }));
    await tester.tap(logInButton);
    await tester.pump();

    expect(find.text('This field is required.'), findsNWidgets(2));
    expect(calls, 0);
  });

  testWidgets('the right password logs in and closes the page', (tester) async {
    final api = apiWith(server);
    final results = await openLogin(tester, api);
    await tester.enterText(field('Username'), ' ayu ');
    await tester.enterText(field('Password'), 'garden123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsNothing);
    expect(results, [true]);
    expect(api.session?.token, 'tok');
    expect(api.session?.name, 'Ayu Lestari');
  });

  testWidgets('the button waits while the request runs', (tester) async {
    final answer = Completer<http.Response>();
    await openLogin(tester, apiWith((_) => answer.future));
    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.tap(logInButton);
    await tester.pump();

    final busy = find.widgetWithText(AppButton, 'Logging in…');
    expect(busy, findsOneWidget);
    expect(tester.widget<AppButton>(busy).onPressed, isNull);
    answer.complete(await server(http.Request('POST', Uri())
      ..body = jsonEncode({'username': 'ayu', 'password': 'garden123'})));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('Back closes the page without logging in', (tester) async {
    final api = apiWith(server);
    final results = await openLogin(tester, api);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(results, [null]);
    expect(api.session, isNull);
  });

  testWidgets('no layout errors at 200% text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openLogin(tester, apiWith(server));
    // The button is below the fold, so scroll to it.
    await tester.scrollUntilVisible(logInButton, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(logInButton);
    await tester.pump();
    expect(find.text('This field is required.'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
