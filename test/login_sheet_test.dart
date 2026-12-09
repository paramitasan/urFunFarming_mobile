import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/main.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';

const title = 'Log in to ask a question';
const message = 'Questions and answers are saved to your account. '
    'Log in or create one to start.';

http.Response reply(Object body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

const user = {
  'username': 'ayu',
  'display_name': 'Ayu Lestari',
  'is_grower': true,
  'is_buyer': true,
};

/// A fake server with one account, ayu / garden123.
MarketApi fakeApi({MarketSession? session}) =>
    MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      switch (r.url.path) {
        case '/api/auth/login/':
          return reply({'token': 'tok', ...user});
        case '/api/auth/me/':
          return reply(user);
        default:
          return reply({
            'count': 0,
            'page': 1,
            'pages': 1,
            'num_pages': 1,
            'results': []
          });
      }
    }), session: session);

/// The app on the Forum tab, a page visitors can open.
Future<void> pumpForum(WidgetTester tester, MarketApi api,
    {Size size = const Size(390, 844), double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MyApp(marketApi: api));
  await tester.pumpAndSettle();
  await tester.tap(find.descendant(
      of: find.byType(MainNavBar), matching: find.text('Forum')));
  await tester.pumpAndSettle();
}

/// Asks for a log in the way a page's button would; [answers] gets the
/// result once it is known.
Future<void> ask(WidgetTester tester, List<bool> answers) async {
  final context = tester.element(find.byType(ForumPage));
  requireLogin(context, title: title, message: message).then(answers.add);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
    of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

void main() {
  testWidgets('a visitor gets the sheet with its title, message and actions',
      (tester) async {
    await pumpForum(tester, fakeApi());
    final answers = <bool>[];
    await ask(tester, answers);

    expect(find.byType(LoginSheet), findsOneWidget);
    expect(find.text(title), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    final logIn = find.widgetWithText(AppButton, 'Log in');
    final create = find.widgetWithText(AppButton, 'Create account');
    // Figma: 342 x 48 buttons, 10 apart, 24 from the edges.
    expect(tester.getSize(logIn), const Size(342, 48));
    expect(tester.getSize(create), const Size(342, 48));
    expect(tester.getTopLeft(create).dy - tester.getBottomLeft(logIn).dy, 10);
    expect(tester.getTopLeft(logIn).dx, 24);
    final keep =
        tester.getSize(find.widgetWithText(TextButton, 'Keep browsing'));
    expect(keep.height, greaterThanOrEqualTo(44));
    expect(keep.width, greaterThanOrEqualTo(44));
    expect(answers, isEmpty);
  });

  testWidgets('Keep browsing closes the sheet and answers false',
      (tester) async {
    await pumpForum(tester, fakeApi());
    final answers = <bool>[];
    await ask(tester, answers);
    await tester.tap(find.text('Keep browsing'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginSheet), findsNothing);
    expect(find.byType(ForumPage), findsOneWidget);
    expect(answers, [false]);
  });

  testWidgets('a tap outside the sheet answers false', (tester) async {
    await pumpForum(tester, fakeApi());
    final answers = <bool>[];
    await ask(tester, answers);
    await tester.tapAt(const Offset(195, 60));
    await tester.pumpAndSettle();

    expect(find.byType(LoginSheet), findsNothing);
    expect(answers, [false]);
  });

  testWidgets('Log in opens the login page; logging in answers true',
      (tester) async {
    await pumpForum(tester, fakeApi());
    final answers = <bool>[];
    await ask(tester, answers);
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSheet), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);

    await tester.enterText(field('Username'), 'ayu');
    await tester.enterText(field('Password'), 'garden123');
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(answers, [true]);
    // Back on the page that asked, now with the avatar in the app bar.
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(ForumPage), findsOneWidget);
    expect(find.byType(ProfileMenuButton), findsOneWidget);
  });

  testWidgets('going back from the login page answers false', (tester) async {
    await pumpForum(tester, fakeApi());
    final answers = <bool>[];
    await ask(tester, answers);
    await tester.tap(find.widgetWithText(AppButton, 'Log in'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    expect(answers, [false]);
    expect(find.byType(ForumPage), findsOneWidget);
    expect(find.byType(ProfileMenuButton), findsNothing);
  });

  testWidgets('Create account opens the register page', (tester) async {
    await pumpForum(tester, fakeApi());
    await ask(tester, []);
    await tester.tap(find.widgetWithText(AppButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginSheet), findsNothing);
    expect(find.byType(RegisterPage), findsOneWidget);
  });

  testWidgets('two quick taps on Log in open one login page', (tester) async {
    await pumpForum(tester, fakeApi());
    await ask(tester, []);
    final button = find.widgetWithText(AppButton, 'Log in');
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(ForumPage), findsOneWidget);
  });

  testWidgets('a logged-in user gets true and no sheet', (tester) async {
    final api = fakeApi(session: const MarketSession('t', 'Ayu Lestari', true));
    await pumpForum(tester, api);
    final answers = <bool>[];
    await ask(tester, answers);

    expect(find.byType(LoginSheet), findsNothing);
    expect(answers, [true]);
  });

  testWidgets('no layout errors on a small phone at 200% text', (tester) async {
    await pumpForum(tester, fakeApi(),
        size: const Size(320, 568), textScale: 2);
    await ask(tester, []);

    expect(find.byType(LoginSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Keep browsing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep browsing'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
