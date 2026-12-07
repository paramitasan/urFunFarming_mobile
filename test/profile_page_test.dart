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

const roleError = 'Pick at least one role: growing, buying, or both.';
const checkFields = 'Some fields need another look.';

void main() {
  testWidgets('the card shows the name, username and roles from me',
      (tester) async {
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
    testWidgets('starts with what me gives and nothing made up',
        (tester) async {
      await pumpProfile(tester, meApi({...idris, 'is_buyer': false}));

      expect(textOf(tester, 'Display name'), 'Muhamad Idris');
      expect(textOf(tester, 'Username'), 'idris_k');
      expect(tester.widget<TextField>(field('Username')).enabled, isFalse);
      for (final label in [
        'Bio',
        'Area',
        'City',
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

    testWidgets('Save says saving is not available yet', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen));
      await tester.enterText(field('Bio'), 'Tomatoes on a balcony.');
      await tester.enterText(field('Email'), 'idris@example.com');
      await save(tester);

      expect(
          find.widgetWithText(
              AppAlert, 'Saving your profile is not available yet.'),
          findsOneWidget);
      expect(tester.widget<AppAlert>(find.byType(AppAlert)).error, isTrue);
      // What was typed stays, and no endpoint is guessed.
      expect(textOf(tester, 'Bio'), 'Tomatoes on a balcony.');
      expect(seen, hasLength(1));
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

    testWidgets('Update password says it is not available yet', (tester) async {
      final seen = <http.Request>[];
      await pumpProfile(tester, meApi(idris, seen: seen));
      for (final label in ['Current password', 'New password']) {
        expect(tester.widget<TextField>(field(label)).obscureText, isTrue);
      }
      await tester.enterText(field('Current password'), 'garden123');
      await tester.enterText(field('New password'), 'harvest456');
      await tester.enterText(field('Confirm new password'), 'harvest456');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final alert = find.widgetWithText(
          AppAlert, 'Changing your password is not available yet.');
      expect(alert, findsOneWidget);
      // Shown in the card, just above its button.
      expect(
          tester.getRect(alert).bottom, lessThan(tester.getRect(update).top));
      expect(find.text('This field is required.'), findsNothing);
      expect(seen, hasLength(1));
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

    testWidgets('Delete my account says it is not available yet',
        (tester) async {
      final seen = <http.Request>[];
      final api = meApi(idris, seen: seen);
      await pumpProfile(tester, api);
      await openSheet(tester);
      await tester.enterText(
          field('Type your password to confirm'), 'garden123');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(
          find.widgetWithText(
              AppAlert, 'Deleting your account is not available yet.'),
          findsOneWidget);
      // Nothing was deleted: the sheet stays and the session is kept.
      expect(sheetTitle, findsOneWidget);
      expect(api.session, isNotNull);
      expect(seen, hasLength(1));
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
