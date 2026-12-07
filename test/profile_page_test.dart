import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/profile_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';

const session = MarketSession('tok', 'Muhamad Idris', true);

/// A fake server whose GET /api/auth/me/ answers [me] with [status].
MarketApi meApi(Map<String, Object?> me,
        {int status = 200, List<http.Request>? seen}) =>
    MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      seen?.add(r);
      return http.Response(jsonEncode(me), status,
          headers: {'content-type': 'application/json'});
    }), session: session);

const idris = {
  'username': 'idris_k',
  'display_name': 'Muhamad Idris',
  'is_grower': true,
  'is_buyer': true,
};

Future<void> pumpProfile(WidgetTester tester, MarketApi api) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester
      .pumpWidget(MaterialApp(theme: appTheme(), home: ProfilePage(api: api)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the card shows the name, username and roles from me',
      (tester) async {
    final seen = <http.Request>[];
    await pumpProfile(tester, meApi(idris, seen: seen));

    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('MI'), findsOneWidget);
    expect(find.text('Muhamad Idris'), findsOneWidget);
    expect(find.text('@idris_k'), findsOneWidget);
    expect(find.text('Grower'), findsOneWidget);
    expect(find.text('Buyer'), findsOneWidget);
    // Nothing the API does not give is made up.
    expect(find.textContaining('Member since'), findsNothing);
    expect(seen.single.url.path, '/api/auth/me/');
    expect(seen.single.headers['Authorization'], 'Token tok');
  });

  testWidgets('a buyer gets only the Buyer tag', (tester) async {
    await pumpProfile(tester, meApi({...idris, 'is_grower': false}));
    expect(find.text('Grower'), findsNothing);
    expect(find.text('Buyer'), findsOneWidget);
  });

  testWidgets('View public profile says it is not available yet',
      (tester) async {
    await pumpProfile(tester, meApi(idris));
    await tester.tap(find.widgetWithText(AppButton, 'View public profile'));
    await tester.pump();
    expect(find.text('Public profiles are not available yet.'), findsOneWidget);
  });

  testWidgets('an ended session shows the error and can retry', (tester) async {
    final api = meApi({'detail': 'Invalid token.'}, status: 401);
    await pumpProfile(tester, api);

    expect(
        find.widgetWithText(AppAlert, 'Your session has ended. Log in again.'),
        findsOneWidget);
    expect(api.session, isNull);
    expect(find.text('Muhamad Idris'), findsNothing);
    expect(find.widgetWithText(AppButton, 'Try again'), findsOneWidget);
  });

  testWidgets('Try again loads the profile once the server answers',
      (tester) async {
    var fail = true;
    final api =
        MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      if (fail) throw http.ClientException('offline');
      return http.Response(jsonEncode(idris), 200,
          headers: {'content-type': 'application/json'});
    }), session: session);
    await pumpProfile(tester, api);
    expect(find.byType(AppAlert), findsOneWidget);

    fail = false;
    await tester.tap(find.widgetWithText(AppButton, 'Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(AppAlert), findsNothing);
    expect(find.text('@idris_k'), findsOneWidget);
  });

  testWidgets('no layout errors at 200% text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
        MaterialApp(theme: appTheme(), home: ProfilePage(api: meApi(idris))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
