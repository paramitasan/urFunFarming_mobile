// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';

/// Figma: Home / Hero, the visitor's first card, on the sky for the time
/// of day.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.period,
    required this.onStartGrowing,
    required this.onBrowseMarket,
  });

  final PartOfDay period;
  final VoidCallback onStartGrowing;
  final VoidCallback onBrowseMarket;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadii.lg);
    return LayoutBuilder(
      builder: (context, box) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: SkyScene.hero(period: period)),
            // The buttons end 26 px above the skyline.
            Padding(
              padding: EdgeInsets.fromLTRB(
                21,
                25,
                21,
                SkyScene.skylineHeight(box.maxWidth) + 26,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Some of us grow.\nSome of us eat.\nMost of us do both.',
                      style: AppText.h1.copyWith(color: colors.onSurface),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Journal your plants, plan care around the forecast, '
                    'share the surplus.',
                    style: AppText.small.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppButton(
                        label: 'Start growing',
                        onPressed: onStartGrowing,
                        small: true,
                      ),
                      AppButton(
                        label: 'Browse market',
                        onPressed: onBrowseMarket,
                        style: AppButtonStyle.outline,
                        small: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
