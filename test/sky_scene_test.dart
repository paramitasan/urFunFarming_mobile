import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';

Future<void> pumpScene(WidgetTester tester, PartOfDay period,
        {bool hero = false}) =>
    tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 350,
          height: hero ? 373 : 176,
          child:
              hero ? SkyScene.hero(period: period) : SkyScene(period: period),
        ),
      ),
    ));

/// Figma x/y of the item in the scene.
Offset fromTopLeft(WidgetTester tester, String key) =>
    tester.getTopLeft(find.byKey(ValueKey(key))) -
    tester.getTopLeft(find.byType(SkyScene));

/// Where the item is drawn: later ones cover earlier ones.
int layer(WidgetTester tester, String key) => tester
    .widget<Stack>(find
        .descendant(of: find.byType(SkyScene), matching: find.byType(Stack))
        .first)
    .children
    .indexWhere((c) => c.key == ValueKey(key));

/// Gap from the scene's top right corner to the item's, like Figma.
Offset fromTopRight(WidgetTester tester, String key) {
  final scene = tester.getRect(find.byType(SkyScene));
  final item = tester.getRect(find.byKey(ValueKey(key)));
  return Offset(scene.right - item.right, item.top - scene.top);
}

BoxDecoration discOf(WidgetTester tester, String key) => tester
    .widget<Container>(find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(Container)))
    .decoration! as BoxDecoration;

void main() {
  for (final (period, sky, sun, cloud) in [
    (
      PartOfDay.morning,
      [AppColors.skyDawn, AppColors.background],
      (const Offset(14, 40), AppColors.amber),
      const Offset(34, 34),
    ),
    (
      PartOfDay.afternoon,
      [AppColors.background, AppColors.background],
      (const Offset(18, 8), AppColors.amber),
      const Offset(30, 48),
    ),
    (
      PartOfDay.evening,
      [AppColors.skyDusk, AppColors.background],
      (const Offset(52, 40), AppColors.sunEvening),
      const Offset(4, 26),
    ),
    (
      PartOfDay.night,
      [AppColors.skyNight, AppColors.skyNightHaze, AppColors.background],
      null,
      const Offset(30, 48),
    ),
  ]) {
    testWidgets('the ${period.name} sky matches Figma', (tester) async {
      await pumpScene(tester, period);
      final night = period == PartOfDay.night;

      final box = tester.widget<DecoratedBox>(find
          .descendant(
              of: find.byType(SkyScene), matching: find.byType(DecoratedBox))
          .first);
      expect(
          ((box.decoration as BoxDecoration).gradient! as LinearGradient)
              .colors,
          sky);

      if (sun != null) {
        expect(fromTopRight(tester, 'sun'), sun.$1);
        expect(tester.getSize(find.byKey(const ValueKey('sun'))),
            const Size(46, 46));
        expect(discOf(tester, 'sun').color, sun.$2);
        expect(discOf(tester, 'sun').border!.top.color, AppColors.forest);
      } else {
        expect(find.byKey(const ValueKey('sun')), findsNothing);
      }
      expect(find.byKey(const ValueKey('moon')),
          night ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('stars')),
          night ? findsOneWidget : findsNothing);
      if (night) {
        expect(fromTopRight(tester, 'moon'), const Offset(26, 18));
        expect(discOf(tester, 'moon').color, AppColors.moon);
        expect(discOf(tester, 'moon').boxShadow!.single.blurRadius, 18);
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('stars')),
                matching: find.byType(Container)),
            findsNWidgets(9));
      }

      expect(fromTopRight(tester, 'cloud'), cloud);
      final skyline = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect((skyline.bytesLoader as SvgAssetLoader).assetName,
          night ? SkyScene.skylineNight : SkyScene.skylineDay);
      final scene = tester.getRect(find.byType(SkyScene));
      expect(tester.getRect(find.byType(SvgPicture)),
          Rect.fromLTWH(scene.left, scene.bottom - 112, 350, 112));
    });
  }

  // Figma: Home / Hero, 350 x 373, skyline at y261.
  for (final (period, sunOrMoon, cloud) in [
    (PartOfDay.morning, const Offset(290, 42), const Offset(250, 247)),
    (PartOfDay.afternoon, const Offset(292, 12), const Offset(250, 247)),
    (PartOfDay.evening, const Offset(276, 242), const Offset(206, 246)),
    (PartOfDay.night, const Offset(296, 20), const Offset(250, 247)),
  ]) {
    testWidgets('the ${period.name} hero sky matches Figma', (tester) async {
      await pumpScene(tester, period, hero: true);
      final night = period == PartOfDay.night;
      expect(fromTopLeft(tester, night ? 'moon' : 'sun'), sunOrMoon);
      expect(fromTopLeft(tester, 'cloud'), cloud);
      expect(
          tester.getRect(find.byKey(const ValueKey('skyline'))),
          const Rect.fromLTWH(0, 261, 350, 112)
              .shift(tester.getTopLeft(find.byType(SkyScene))));
      // The cloud sits on the buildings; the evening sun sets behind them.
      expect(layer(tester, 'cloud'), greaterThan(layer(tester, 'skyline')));
      if (period == PartOfDay.evening) {
        expect(layer(tester, 'sun'), lessThan(layer(tester, 'skyline')));
      }
      if (night) {
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('stars')),
                matching: find.byType(Container)),
            findsNWidgets(11));
      }
    });
  }

  test('the skyline and cloud are bundled', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final day = await rootBundle.loadString(SkyScene.skylineDay);
    final night = await rootBundle.loadString(SkyScene.skylineNight);
    expect(day, startsWith('<svg width="350" height="112"'));
    expect(night, contains('opacity="0.5"'));
    expect(night, contains('#F4B84C'));
    expect(day, isNot(contains('#F4B84C')));
    expect((await rootBundle.load('assets/images/cloud.png')).lengthInBytes,
        greaterThan(0));
  });
}
