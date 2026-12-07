import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';

Future<void> pump(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: child,
        ),
      ),
    ));

OutlineInputBorder fieldBorder(WidgetTester tester, String label) {
  final field = tester.widget<TextField>(find.descendant(
      of: find.widgetWithText(AppField, label),
      matching: find.byType(TextField)));
  return field.decoration!.enabledBorder! as OutlineInputBorder;
}

void main() {
  testWidgets('a field shows its helper, or the error in red', (tester) async {
    await pump(
        tester,
        const Column(children: [
          AppField(label: 'Username', helper: 'Letters, numbers and _ only'),
          AppField(label: 'Email', error: 'Enter a valid email address.'),
        ]));

    expect(find.text('Letters, numbers and _ only'), findsOneWidget);
    expect(fieldBorder(tester, 'Username').borderSide.color, AppColors.border);
    expect(fieldBorder(tester, 'Email').borderSide.color, AppColors.danger);
    expect(fieldBorder(tester, 'Email').borderSide.width, 1.5);
    expect(
        tester
            .widget<Text>(find.text('Enter a valid email address.'))
            .style!
            .color,
        AppColors.danger);
    // One line is 48 high, as in Figma.
    expect(
        tester
            .getSize(find.descendant(
                of: find.widgetWithText(AppField, 'Username'),
                matching: find.byType(TextField)))
            .height,
        48);
  });

  testWidgets('a role card ticks and unticks', (tester) async {
    var picked = false;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => RoleCard(
            title: 'I grow food',
            description: 'Gardens, a journal, care planning and harvest '
                'listings.',
            selected: picked,
            onChanged: (value) => setState(() => picked = value),
          ),
        ),
      ),
    ));
    bool? checked() => tester
        .widget<Semantics>(find
            .descendant(
                of: find.byType(RoleCard), matching: find.byType(Semantics))
            .first)
        .properties
        .checked;

    expect(checked(), isFalse);
    await tester.tap(find.text('I grow food'));
    await tester.pump();
    expect(picked, isTrue);
    expect(checked(), isTrue);
    await tester.tap(find.text('I grow food'));
    await tester.pump();
    expect(picked, isFalse);
  });

  testWidgets('alerts come in a success and an error tone', (tester) async {
    await pump(
        tester,
        const Column(children: [
          AppAlert('Profile saved.'),
          AppAlert('Wrong password.', error: true),
        ]));
    Color color(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;
    expect(color('Profile saved.'), AppColors.forest);
    expect(color('Wrong password.'), AppColors.danger);
  });

  testWidgets('buttons are 48 high, or 44 when small', (tester) async {
    await pump(
        tester,
        Column(children: [
          AppButton(label: 'Log in', onPressed: () {}, expand: true),
          AppButton(
              label: 'Cancel',
              onPressed: () {},
              small: true,
              style: AppButtonStyle.outline),
        ]));
    expect(tester.getSize(find.byType(AppButton).first).height, 48);
    // Full width inside the 20 px page padding.
    expect(tester.getSize(find.byType(AppButton).first).width,
        tester.getSize(find.byType(SingleChildScrollView)).width - 40);
    expect(tester.getSize(find.byType(AppButton).last).height, 44);
  });

  testWidgets('the back bar closes the page', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              appBar: BackTopBar(),
              body: FormPageHeading(
                  title: 'Welcome back', subtitle: 'Log in to continue.'),
            ),
          )),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets('no layout errors at 200% text', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(
        tester,
        FormSection(
          title: 'Profile details',
          subtitle: 'Shown on your profile.',
          children: [
            const AppField(
                label: 'Display name', hint: 'How neighbors see you'),
            RoleCard(
                title: 'I buy local produce',
                description: 'Browse listings and contact growers for pickup.',
                selected: true,
                onChanged: (_) {}),
            const AppAlert('That username and password don\'t match.',
                error: true),
            AppButton(label: 'Create account', onPressed: () {}, expand: true),
          ],
        ));
    expect(tester.takeException(), isNull);
  });
}
