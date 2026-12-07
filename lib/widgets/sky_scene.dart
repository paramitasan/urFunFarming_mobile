// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// The Figma sky for a time of day, with the skyline at the bottom; fills
/// its parent.
class SkyScene extends StatelessWidget {
  /// The greeting card's sky.
  const SkyScene({super.key, required this.period}) : hero = false;

  /// The taller sky of the visitor's Home hero.
  const SkyScene.hero({super.key, required this.period}) : hero = true;

  final PartOfDay period;
  final bool hero;

  static const skylineDay = 'assets/images/skyline_day.svg';
  static const skylineNight = 'assets/images/skyline_night.svg';

  /// The skyline keeps Figma's 350 x 112 shape at any width.
  static double skylineHeight(double width) => width * 112 / 350;

  // Figma x/y/size of the stars on the 350 px wide greeting card.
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

  // The hero's stars, over its 261 px of sky above the skyline.
  static const _heroStars = [
    (40.0, 10.0, 2.0),
    (130.0, 8.0, 3.0),
    (214.0, 12.0, 2.0),
    (262.0, 18.0, 2.0),
    (336.0, 60.0, 3.0),
    (322.0, 98.0, 2.0),
    (338.0, 150.0, 2.0),
    (336.0, 208.0, 2.0),
    (40.0, 248.0, 2.0),
    (122.0, 250.0, 3.0),
    (198.0, 244.0, 2.0),
  ];

  bool get _night => period == PartOfDay.night;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: _sky()),
        child: LayoutBuilder(
          builder: (context, box) {
            final skyline = skylineHeight(box.maxWidth);
            return Stack(
              children: hero
                  ? _heroSky(skyline, box.maxHeight - skyline)
                  : _greetingSky(skyline),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _greetingSky(double skyline) {
    final (cloudRight, cloudTop) = switch (period) {
      PartOfDay.morning => (34.0, 34.0),
      PartOfDay.evening => (4.0, 26.0),
      PartOfDay.afternoon || PartOfDay.night => (30.0, 48.0),
    };
    return [
      if (_night) ...[
        _starField([
          for (final (x, y, size) in _stars) (350 - x - size, y, size),
        ]),
        Positioned(
            key: const ValueKey('moon'), right: 26, top: 18, child: _moon),
      ] else
        Positioned(
          key: const ValueKey('sun'),
          right: switch (period) {
            PartOfDay.evening => 52.0,
            PartOfDay.afternoon => 18.0,
            _ => 14.0,
          },
          top: period == PartOfDay.afternoon ? 8 : 40,
          child: _sun,
        ),
      Positioned(
        key: const ValueKey('cloud'),
        right: cloudRight,
        top: cloudTop,
        child: _cloud,
      ),
      _skylineAt(skyline),
    ];
  }

  // Figma: Home / Hero. The setting sun and the cloud sit on the skyline,
  // so they keep to it when the text makes the card taller.
  List<Widget> _heroSky(double skyline, double sky) {
    final evening = period == PartOfDay.evening;
    return [
      if (_night) ...[
        _starField([
          for (final (x, y, size) in _heroStars)
            (350 - x - size, y * sky / 261, size),
        ]),
        Positioned(
            key: const ValueKey('moon'), right: 20, top: 20, child: _moon),
      ],
      if (evening)
        Positioned(
          key: const ValueKey('sun'),
          right: 28,
          bottom: skyline - 27,
          child: _sun,
        ),
      _skylineAt(skyline),
      if (!_night && !evening)
        Positioned(
          key: const ValueKey('sun'),
          right: period == PartOfDay.afternoon ? 12 : 14,
          top: period == PartOfDay.afternoon ? 12 : 42,
          child: _sun,
        ),
      Positioned(
        key: const ValueKey('cloud'),
        right: evening ? 60 : 16,
        bottom: skyline - (evening ? 14 : 15),
        child: _cloud,
      ),
    ];
  }

  Widget get _sun => _disc(
        46,
        period == PartOfDay.evening ? AppColors.sunEvening : AppColors.amber,
        AppColors.forest,
        1.5,
      );

  Widget get _moon => _disc(34, AppColors.moon, AppColors.moonRing, 1, [
        const BoxShadow(
          color: Color(0xF2FFF7DB),
          blurRadius: 18,
          spreadRadius: 6,
        ),
      ]);

  Widget get _cloud => Opacity(
        opacity: _night ? 0.95 : 1,
        child: Image.asset(
          'assets/images/cloud.png',
          width: 84,
          height: 29,
          fit: BoxFit.fill,
        ),
      );

  // Stars as (right, top, size).
  static Widget _starField(List<(double, double, double)> stars) {
    return Positioned.fill(
      key: const ValueKey('stars'),
      child: Opacity(
        opacity: 0.95,
        child: Stack(
          children: [
            for (final (right, top, size) in stars)
              Positioned(
                right: right,
                top: top,
                child: _disc(size, AppColors.star),
              ),
          ],
        ),
      ),
    );
  }

  Widget _skylineAt(double height) {
    return Positioned(
      key: const ValueKey('skyline'),
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: SvgPicture.asset(
        _night ? skylineNight : skylineDay,
        fit: BoxFit.fill,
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
