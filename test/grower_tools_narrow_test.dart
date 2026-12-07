import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// The grower tools bar at [width], in the real Poppins so the labels are
/// as wide as on a phone.
Future<void> pumpBar(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: appTheme(),
    home: Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child:
              GrowerToolsBar(current: AppDestination.gardens, onSelect: (_) {}),
        ),
      ),
    ),
  ));
}

Finder get icons => find.descendant(
    of: find.byType(GrowerToolsBar), matching: find.byType(SvgIcon));

/// The label's size on screen, after any shrinking.
double labelSize(WidgetTester tester, String label) {
  final text = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(label), matching: find.byType(RichText)));
  return text.textScaler.scale(text.text.style!.fontSize!);
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Poppins');
    for (final weight in ['Medium', 'SemiBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Poppins-$weight.ttf'));
    }
    await loader.load();
  });

  testWidgets('under 360 px wide the icons go and the labels keep 12 px',
      (tester) async {
    await pumpBar(tester, 320);
    expect(icons, findsNothing);
    for (final label in ['My gardens', 'Plant journal', 'Plant care']) {
      expect(labelSize(tester, label), 12, reason: label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('from 360 px wide the icons stay', (tester) async {
    await pumpBar(tester, 360);
    expect(icons, findsNWidgets(3));
    await pumpBar(tester, 390);
    expect(icons, findsNWidgets(3));
    expect(labelSize(tester, 'Plant journal'), 12);
  });
}
