// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// The Figma greeting card sky for a time of day; fills its parent.
class SkyScene extends StatelessWidget {
  const SkyScene({super.key, required this.period});

  final PartOfDay period;

  static const skylineDay = 'assets/images/skyline_day.svg';
  static const skylineNight = 'assets/images/skyline_night.svg';

  /// The skyline keeps Figma's 350 x 112 shape at any width.
  static double skylineHeight(double width) => width * 112 / 350;

  // Figma x/y/size of the stars on the 350 px wide card.
  static const _stars = [
    (46.0, 8.0, 2.0),
    (122.0, 7.0, 2.0),
    (196.0, 12.0, 3.0),
    (226.0, 36.0, 2.0),
    (252.0, 14.0, 2.0),
    (270.0, 56.0, 3.0),
    (338.0, 14.0, 2.0),
    (334.0, 66.0, 2.0),
    (214.0, 64.0, 2.0),
  ];

  @override
  Widget build(BuildContext context) {
    final night = period == PartOfDay.night;
    final (cloudRight, cloudTop) = switch (period) {
      PartOfDay.morning => (34.0, 34.0),
      PartOfDay.evening => (4.0, 26.0),
      PartOfDay.afternoon || PartOfDay.night => (30.0, 48.0),
    };
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: _sky()),
        child: Stack(
          children: [
            if (night) ...[
              Positioned.fill(
                key: const ValueKey('stars'),
                child: Opacity(
                  opacity: 0.95,
                  child: Stack(
                    children: [
                      for (final (x, y, size) in _stars)
                        Positioned(
                          right: 350 - x - size,
                          top: y,
                          child: _disc(size, AppColors.star),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                key: const ValueKey('moon'),
                right: 26,
                top: 18,
                child: _disc(34, AppColors.moon, AppColors.moonRing, 1, [
                  const BoxShadow(
                    color: Color(0xF2FFF7DB),
                    blurRadius: 18,
                    spreadRadius: 6,
                  ),
                ]),
              ),
            ] else
              Positioned(
                key: const ValueKey('sun'),
                right: switch (period) {
                  PartOfDay.evening => 52.0,
                  PartOfDay.afternoon => 18.0,
                  _ => 14.0,
                },
                top: period == PartOfDay.afternoon ? 8 : 40,
                child: _disc(
                  46,
                  period == PartOfDay.evening
                      ? AppColors.sunEvening
                      : AppColors.amber,
                  AppColors.forest,
                  1.5,
                ),
              ),
            Positioned(
              key: const ValueKey('cloud'),
              right: cloudRight,
              top: cloudTop,
              child: Opacity(
                opacity: night ? 0.95 : 1,
                child: Image.asset(
                  'assets/images/cloud.png',
                  width: 84,
                  height: 29,
                  fit: BoxFit.fill,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LayoutBuilder(
                builder: (context, box) => SizedBox(
                  height: skylineHeight(box.maxWidth),
                  child: SvgPicture.asset(
                    night ? skylineNight : skylineDay,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Gradient _sky() {
    const ground = AppColors.background;
    final colors = switch (period) {
      PartOfDay.morning => const [AppColors.skyDawn, ground],
      PartOfDay.afternoon => const [ground, ground],
      PartOfDay.evening => const [AppColors.skyDusk, ground],
      PartOfDay.night => const [
          AppColors.skyNight,
          AppColors.skyNightHaze,
          ground,
        ],
    };
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
      stops: colors.length == 3 ? const [0, 0.55, 1] : null,
    );
  }

  static Widget _disc(
    double size,
    Color fill, [
    Color? ring,
    double width = 0,
    List<BoxShadow>? glow,
  ]) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: ring == null ? null : Border.all(color: ring, width: width),
        boxShadow: glow,
      ),
    );
  }
}
