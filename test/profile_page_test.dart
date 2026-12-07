import 'dart:convert';
import 'package:flutter/services.dart';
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
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';

const session = MarketSession('tok', 'Muhamad Idris', true);

http.Response reply(Object? body, [int status = 200]) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});

/// A fake server that answers [me] with [status], unless [answer] gives a
/// reply for the request.
MarketApi meApi(Map<String, Object?> me,
        {int status = 200,
        List<http.Request>? seen,
        http.Response? Function(http.Request)? answer}) =>
    MarketApi(Uri.parse('https://example.test'), MockClient((r) async {
      seen?.add(r);
      return answer?.call(r) ?? reply(me, status);
    }), session: session);

const idris = {
  'username': 'idris_k',
  'display_name': 'Muhamad Idris',
  'is_grower': true,
  'is_buyer': true,
};

Future<void> pumpProfile(WidgetTester tester, MarketApi api) async {
  tester.view.physicalSize = const Size(390, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester
      .pumpWidget(MaterialApp(theme: appTheme(), home: ProfilePage(api: api)));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.descendant(
    of: find.widgetWithText(AppField, label), matching: find.byType(TextField));

String textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

bool ticked(WidgetTester tester, String title) =>
    tester.widget<RoleCard>(find.widgetWithText(RoleCard, title)).selected;

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(AppButton, 'Save changes'));
  await tester.pumpAndSettle();
}

const full = {
  ...idris,
  'bio': 'Tomatoes on a balcony.',
  'phone': '+62 812 3456 7890',
  'contact_email': 'idris@example.com',
  'location': '31.74.01.1001',
  'area': 'Tebet',
  'city': 'Jakarta Selatan',
};

bool isPost(http.Request r, String path) =>
    r.method == 'POST' && r.url.path == path;

const roleError = 'Pick at least one role: growing, buying, or both.';
const checkFields = 'Some fields need another look.';

void main() {
  testWidgets('the card shows the name, username and roles', (tester) async {
    final seen = <http.Request>[];
    await pumpProfile(tester, meApi(idris, seen: seen));

    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('MI'), findsOneWidget);
    // The card's name; the form's field holds it too.
    expect(
        find.byWidgetPredicate((w) => w is Text && w.data == 'Muhamad Idris'),
        findsOneWidget);
    expect(find.text('@idris_k'), findsOneWidget);
    expect(find.text('Grower'), findsOneWidget);
    expect(find.text('Buyer'), findsOneWidget);
    // Nothing the API does not give is made up.
    expect(find.textContaining('Member since'), findsNothing);
    expect(seen.single.url.path, '/api/auth/profile/');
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

  testWidgets('a reply without a name still shows the page', (tester) async {
    await pumpProfile(tester, meApi({}));

    expect(tester.takeException(), isNull);
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('@'), findsOneWidget);
    expect(
        find.widgetWithText(AppButton, 'View public profile'), findsOneWidget);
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

  group('the form', () {
    testWidgets('starts with the whole profile', (tester) async {
      await pumpProfile(tester, meApi(full));
      expect(textOf(tester, 'Bio'), 'Tomatoes on a balcony.');
      expect(textOf(tester, 'Your area'), 'Tebet, Jakarta Selatan');
      expect(textOf(tester, 'WhatsApp or phone'), '+62 812 3456 7890');
      expect(textOf(tester, 'Email'), 'idris@example.com');
      // A picker, not a text box.
      expect(tester.widget<TextField>(field('Your area')).readOnly, isTrue);
    });

    testWidgets('an empty profile leaves the fields empty', (tester) async {
      await pumpProfile(tester, meApi({...idris, 'is_buyer': false}));

      expect(textOf(tester, 'Display name'), 'Muhamad Idris');
      expect(textOf(tester, 'Username'), 'idris_k');
      expect(tester.widget<TextField>(field('Username')).enabled, isFalse);
      for (final label in [
        'Bio',
        'Your area',
        'WhatsApp or phone',
        'Email',
      ]) {
        expect(textOf(tester, label), isEmpty, reason: label);
      }
      expect(ticked(tester, 'I grow food'), isTrue);
      expect(ticked(tester, 'I buy local produce'), isFalse);
      expect(find.text('Pick one or both.'), findsOneWidget);
    });

    testWidgets('unticking both roles shows the role error', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen));
      await tester.tap(find.widgetWithText(RoleCard, 'I grow food'));
      await tester.tap(find.widgetWithText(RoleCard, 'I buy local produce'));
      await tester.pump();
      await save(tester);

      expect(find.text(roleError), findsOneWidget);
      expect(find.text('Pick one or both.'), findsNothing);
      expect(find.widgetWithText(AppAlert, checkFields), findsOneWidget);
      expect(seen, hasLength(1)); // Only the first me.
    });

    testWidgets('a bad email is marked; an empty one is fine', (tester) async {
      await pumpProfile(tester, meApi(idris));
      await tester.enterText(field('Email'), 'idris@example');
      await save(tester);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.widgetWithText(AppAlert, checkFields), findsOneWidget);

      await tester.enterText(field('Email'), '');
      await save(tester);
      expect(find.text('Enter a valid email address.'), findsNothing);
      expect(find.widgetWithText(AppAlert, checkFields), findsNothing);
    });

    testWidgets('Save sends the form and shows what was saved', (tester) async {
      final seen = <http.Request>[];
      final api = meApi(full, seen: seen, answer: (r) {
        if (!isPost(r, '/api/auth/profile/')) return null;
        return reply({...full, ...jsonDecode(r.body) as Map});
      });
      await pumpProfile(tester, api);
      await tester.enterText(field('Display name'), ' Idris K ');
      await tester.enterText(field('Bio'), 'Chillies now.');
      await tester.tap(find.widgetWithText(RoleCard, 'I grow food'));
      await save(tester);

      expect(jsonDecode(seen.last.body), {
        'display_name': 'Idris K',
        'bio': 'Chillies now.',
        'location': '31.74.01.1001',
        'phone': '+62 812 3456 7890',
        'contact_email': 'idris@example.com',
        'is_grower': false,
        'is_buyer': true,
      });
      expect(seen.last.headers['Authorization'], 'Token tok');
      final alert = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(alert.message,
          'Profile saved. Neighbors will see the changes right away.');
      expect(alert.error, isFalse);
      // The card and the session follow the save.
      expect(find.text('Grower'), findsNothing);
      expect(textOf(tester, 'Display name'), 'Idris K');
      expect(api.session?.name, 'Idris K');
      expect(api.session?.grower, isFalse);
    });

    testWidgets('the server\'s errors are marked on their fields',
        (tester) async {
      await pumpProfile(
          tester,
          meApi(full,
              answer: (r) => isPost(r, '/api/auth/profile/')
                  ? reply({
                      'errors': {
                        'phone': [
                          'Ensure this value has at most 30 characters.'
                        ],
                        'location': ['Select a valid choice.'],
                      }
                    }, 400)
                  : null));
      await save(tester);
      expect(find.widgetWithText(AppAlert, checkFields), findsOneWidget);
      expect(find.text('Ensure this value has at most 30 characters.'),
          findsOneWidget);
      expect(find.text('Select a valid choice.'), findsOneWidget);
      // What was typed stays.
      expect(textOf(tester, 'Bio'), 'Tomatoes on a balcony.');
    });

    testWidgets('the server\'s role error marks the roles', (tester) async {
      await pumpProfile(
          tester,
          meApi(full,
              answer: (r) => isPost(r, '/api/auth/profile/')
                  ? reply({
                      'errors': {
                        '__all__': [roleError]
                      }
                    }, 400)
                  : null));
      await save(tester);
      expect(find.widgetWithText(AppAlert, roleError), findsOneWidget);
      expect(find.text('Pick one or both.'), findsNothing);
    });

    testWidgets('Cancel puts back what was loaded', (tester) async {
      await pumpProfile(tester, meApi(idris));
      await tester.enterText(field('Display name'), 'Someone else');
      await tester.enterText(field('Email'), 'nope');
      await tester.tap(find.widgetWithText(RoleCard, 'I grow food'));
      await tester.tap(find.widgetWithText(RoleCard, 'I buy local produce'));
      await save(tester);
      expect(find.byType(AppAlert), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'Display name'), 'Muhamad Idris');
      expect(textOf(tester, 'Email'), isEmpty);
      expect(ticked(tester, 'I grow food'), isTrue);
      expect(ticked(tester, 'I buy local produce'), isTrue);
      expect(find.byType(AppAlert), findsNothing);
      expect(find.text(roleError), findsNothing);
    });

    testWidgets('the alert is scrolled into view on a phone', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
          MaterialApp(theme: appTheme(), home: ProfilePage(api: meApi(idris))));
      await tester.pumpAndSettle();
      final saveButton = find.widgetWithText(AppButton, 'Save changes');
      await tester.scrollUntilVisible(saveButton, 300,
          scrollable: find
              .byWidgetPredicate((w) =>
                  w is Scrollable && w.axisDirection == AxisDirection.down)
              .first);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      final alert = tester.getRect(find.byType(AppAlert));
      expect(alert.top, greaterThanOrEqualTo(0));
      expect(alert.bottom, lessThanOrEqualTo(844));
    });
  });

  group('change password', () {
    final update = find.widgetWithText(AppButton, 'Update password');

    testWidgets('empty fields are marked and nothing is sent', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen));
      await tester.tap(update);
      await tester.pump();

      expect(find.text('This field is required.'), findsNWidgets(3));
      expect(find.byType(AppAlert), findsNothing);
      expect(seen, hasLength(1));
    });

    testWidgets('a different confirmation is marked', (tester) async {
      await pumpProfile(tester, meApi(idris));
      await tester.enterText(field('Current password'), 'garden123');
      await tester.enterText(field('New password'), 'harvest456');
      await tester.enterText(field('Confirm new password'), 'harvest457');
      await tester.tap(update);
      await tester.pump();
      expect(
          find.text('The two password fields didn’t match.'), findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
    });

    Future<void> fillAndSend(WidgetTester tester) async {
      await tester.enterText(field('Current password'), 'garden123');
      await tester.enterText(field('New password'), 'harvest456');
      await tester.enterText(field('Confirm new password'), 'harvest456');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    testWidgets('Update password sends it and clears the fields',
        (tester) async {
      final seen = <http.Request>[];
      final api = meApi(idris,
          seen: seen,
          answer: (r) => isPost(r, '/api/auth/password/')
              ? reply({'message': 'Password updated.'})
              : null);
      await pumpProfile(tester, api);
      for (final label in ['Current password', 'New password']) {
        expect(tester.widget<TextField>(field(label)).obscureText, isTrue);
      }
      await fillAndSend(tester);

      expect(seen.last.url.path, '/api/auth/password/');
      expect(jsonDecode(seen.last.body), {
        'old_password': 'garden123',
        'new_password1': 'harvest456',
        'new_password2': 'harvest456',
      });
      final alert = find.widgetWithText(AppAlert, 'Password updated.');
      expect(alert, findsOneWidget);
      expect(tester.widget<AppAlert>(alert).error, isFalse);
      // Shown in the card, just above its button.
      expect(
          tester.getRect(alert).bottom, lessThan(tester.getRect(update).top));
      expect(textOf(tester, 'Current password'), isEmpty);
      expect(textOf(tester, 'Confirm new password'), isEmpty);
      expect(api.session, isNotNull);
    });

    testWidgets('the server\'s password errors go under their fields',
        (tester) async {
      await pumpProfile(
          tester,
          meApi(idris,
              answer: (r) => isPost(r, '/api/auth/password/')
                  ? reply({
                      'errors': {
                        'old_password': [
                          'Your old password was entered incorrectly.'
                        ],
                        'new_password2': ['This password is too common.'],
                      }
                    }, 400)
                  : null));
      await fillAndSend(tester);
      expect(find.text('Your old password was entered incorrectly.'),
          findsOneWidget);
      expect(find.text('This password is too common.'), findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
      // Kept, so a typo can be fixed.
      expect(textOf(tester, 'New password'), 'harvest456');
    });

    testWidgets('too many tries says to wait', (tester) async {
      await pumpProfile(
          tester,
          meApi(idris,
              answer: (r) => isPost(r, '/api/auth/password/')
                  ? reply({'detail': 'Request was throttled.'}, 429)
                  : null));
      await fillAndSend(tester);
      expect(
          find.widgetWithText(
              AppAlert, 'Too many attempts. Wait a minute and try again.'),
          findsOneWidget);
    });
  });

  testWidgets('Save, Cancel and the password card keep Figma\'s spacing',
      (tester) async {
    await pumpProfile(tester, meApi(idris));
    final saveButton =
        tester.getRect(find.widgetWithText(AppButton, 'Save changes'));
    final card = tester.getRect(find
        .ancestor(
            of: find.text('Change password'), matching: find.byType(Container))
        .first);
    // Figma: 14 px, Cancel's 21 px line, 20 px.
    expect(card.top - saveButton.bottom, 55);
    expect(
        tester.getSize(find.widgetWithText(TextButton, 'Cancel')).height, 44);
  });

  group('delete account', () {
    final deleteButton = find.widgetWithText(AppButton, 'Delete account…');
    final confirm = find.widgetWithText(AppButton, 'Delete my account');
    final sheetTitle = find.text('Delete your account?');

    Future<void> openSheet(WidgetTester tester) async {
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
    }

    testWidgets('Delete account opens the sheet', (tester) async {
      await pumpProfile(tester, meApi(idris));
      expect(find.text('DANGER ZONE'), findsOneWidget);
      expect(sheetTitle, findsNothing);

      await openSheet(tester);
      expect(sheetTitle, findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      for (final item in [
        'Your profile',
        'Your gardens and plants',
        'Journal entries and their photos',
        'Care tasks',
        'Market listings',
        'Your forum questions and answers',
      ]) {
        expect(find.text('•  $item'), findsOneWidget, reason: item);
      }
      expect(
          tester
              .widget<TextField>(field('Type your password to confirm'))
              .obscureText,
          isTrue);
    });

    testWidgets('an empty password is marked and nothing is sent',
        (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen));
      await openSheet(tester);
      await tester.tap(confirm);
      await tester.pump();

      expect(find.text('This field is required.'), findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
      expect(seen, hasLength(1));
    });

    testWidgets('Delete my account deletes, logs out and leaves the page',
        (tester) async {
      final seen = <http.Request>[];
      final api = meApi(idris,
          seen: seen,
          answer: (r) =>
              isPost(r, '/api/auth/delete/') ? http.Response('', 204) : null);
      tester.view.physicalSize = const Size(390, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(), home: const Scaffold(body: Text('Home page'))));
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => ProfilePage(api: api)));
      await tester.pumpAndSettle();
      await openSheet(tester);
      await tester.enterText(
          field('Type your password to confirm'), 'garden123');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(seen.last.url.path, '/api/auth/delete/');
      expect(jsonDecode(seen.last.body), {'password': 'garden123'});
      expect(api.session, isNull);
      expect(find.byType(ProfilePage), findsNothing);
      expect(find.text('Home page'), findsOneWidget);
      expect(find.text('Your account was deleted.'), findsOneWidget);
    });

    testWidgets('a wrong password is marked and nothing is deleted',
        (tester) async {
      final api = meApi(idris,
          answer: (r) => isPost(r, '/api/auth/delete/')
              ? reply({
                  'errors': {
                    'password': [
                      "That password isn't right. Nothing was deleted."
                    ]
                  }
                }, 400)
              : null);
      await pumpProfile(tester, api);
      await openSheet(tester);
      await tester.enterText(field('Type your password to confirm'), 'nope');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(find.text("That password isn't right. Nothing was deleted."),
          findsOneWidget);
      expect(find.byType(AppAlert), findsNothing);
      expect(sheetTitle, findsOneWidget);
      expect(api.session, isNotNull);
    });

    testWidgets('the last admin sees the server\'s message', (tester) async {
      const onlyAdmin = "You're the only admin. Make someone else a "
          'superuser before deleting this account.';
      await pumpProfile(
          tester,
          meApi(idris,
              answer: (r) => isPost(r, '/api/auth/delete/')
                  ? reply({
                      'errors': {
                        '__all__': [onlyAdmin]
                      }
                    }, 400)
                  : null));
      await openSheet(tester);
      await tester.enterText(
          field('Type your password to confirm'), 'garden123');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppAlert, onlyAdmin), findsOneWidget);
    });

    test('the trash icon is bundled', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final svg = await rootBundle.loadString('assets/icons/trash.svg');
      expect(svg, startsWith('<svg width="22" height="22"'));
    });

    testWidgets('Cancel closes the sheet', (tester) async {
      await pumpProfile(tester, meApi(idris));
      await openSheet(tester);
      await tester.tap(find.descendant(
          of: find.byType(BottomSheet),
          matching: find.widgetWithText(AppButton, 'Cancel')));
      await tester.pumpAndSettle();
      expect(sheetTitle, findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('the sheet fits a small phone at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
          MaterialApp(theme: appTheme(), home: ProfilePage(api: meApi(idris))));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(deleteButton, 300,
          scrollable: find
              .byWidgetPredicate((w) =>
                  w is Scrollable && w.axisDirection == AxisDirection.down)
              .first);
      await openSheet(tester);
      expect(sheetTitle, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('area', () {
    Finder inSheet(Finder f) =>
        find.descendant(of: find.byType(BottomSheet), matching: f);

    Future<void> search(WidgetTester tester, String text) async {
      await tester.tap(field('Your area'));
      await tester.pumpAndSettle();
      await tester.enterText(inSheet(find.byType(TextField)), text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    http.Response? places(http.Request r) =>
        r.url.path == '/api/auth/locations/'
            ? reply([
                {
                  'code': '31.74.01.1002',
                  'label': 'Manggarai, Tebet, Jakarta Selatan'
                },
              ])
            : isPost(r, '/api/auth/profile/')
                ? reply({...full, 'location': '31.74.01.1002'})
                : null;

    testWidgets('picking a village saves its code', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen, answer: places));
      await search(tester, 'mang');

      final asked = seen.where((r) => r.url.path == '/api/auth/locations/');
      // One request after the pause, not one per letter.
      expect(asked.single.url.queryParameters, {'q': 'mang'});
      await tester.tap(inSheet(find.text('Manggarai, Tebet, Jakarta Selatan')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(textOf(tester, 'Your area'), 'Manggarai, Tebet, Jakarta Selatan');

      await save(tester);
      expect(jsonDecode(seen.last.body)['location'], '31.74.01.1002');
    });

    testWidgets('one letter asks for more and sends nothing', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen, answer: places));
      await search(tester, 'm');
      expect(inSheet(find.text('Type at least 2 letters.')), findsOneWidget);
      expect(seen, hasLength(1));
      // Nothing to remove yet.
      expect(inSheet(find.text('Remove my area')), findsNothing);
    });

    testWidgets('no match says so', (tester) async {
      await pumpProfile(
          tester,
          meApi(idris,
              answer: (r) =>
                  r.url.path == '/api/auth/locations/' ? reply([]) : null));
      await search(tester, 'zzz');
      expect(inSheet(find.text('No villages match “zzz”.')), findsOneWidget);
    });

    testWidgets('Remove my area clears it', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(full, seen: seen, answer: places));
      await tester.tap(field('Your area'));
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.text('Remove my area')));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'Your area'), isEmpty);

      await save(tester);
      expect(jsonDecode(seen.last.body)['location'], '');
    });

    testWidgets('Cancel keeps the area', (tester) async {
      await pumpProfile(tester, meApi(full));
      await tester.tap(field('Your area'));
      await tester.pumpAndSettle();
      await tester.tap(inSheet(find.widgetWithText(AppButton, 'Cancel')));
      await tester.pumpAndSettle();
      expect(textOf(tester, 'Your area'), 'Tebet, Jakarta Selatan');
    });

    testWidgets('the sheet fits a small phone at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          home: ProfilePage(api: meApi(full, answer: places))));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(field('Your area'), 300,
          scrollable: find
              .byWidgetPredicate((w) =>
                  w is Scrollable && w.axisDirection == AxisDirection.down)
              .first);
      await tester.ensureVisible(field('Your area'));
      await tester.pumpAndSettle();
      await search(tester, 'mang');
      expect(inSheet(find.text('Manggarai, Tebet, Jakarta Selatan')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('every card lines its content up 21 px in, as in Figma',
      (tester) async {
    await pumpProfile(tester, meApi(idris));
    double inset(String text) =>
        tester.getTopLeft(find.text(text)).dx - 20; // The page's padding.
    expect(inset('Profile details'), 21);
    expect(inset('Change password'), 21);
    expect(inset('DANGER ZONE'), 21);
    expect(tester.getTopLeft(find.byType(AppButton).first).dx - 20, 21);
  });
}
