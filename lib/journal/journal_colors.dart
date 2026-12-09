// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// The colours of one stage or health value, from the Figma "stage/*" and
/// "health/*" tokens. Tags use text, fill and border; the header card,
/// the stripe on entry cards and the dots use solid.
class TagColors {
  const TagColors({
    required this.text,
    required this.fill,
    required this.border,
    required this.solid,
  });

  final Color text;
  final Color fill;
  final Color border;
  final Color solid;
}

extension StageColors on Stage {
  TagColors get colors => switch (this) {
        Stage.seedling => const TagColors(
            text: Color(0xFF3B641C),
            fill: Color(0xFFECF5DF),
            border: Color(0xFFD3E7BC),
            solid: Color(0xFF7FB04A),
          ),
        Stage.vegetative => const TagColors(
            text: Color(0xFF1C5E43),
            fill: Color(0xFFDDF0E6),
            border: Color(0xFFBEDFCD),
            solid: Color(0xFF3F9F74),
          ),
        Stage.flowering => const TagColors(
            text: Color(0xFF8A2D57),
            fill: Color(0xFFF9E6EE),
            border: Color(0xFFEFC9D9),
            solid: Color(0xFFD4709B),
          ),
        Stage.fruiting => const TagColors(
            text: Color(0xFF86460E),
            fill: Color(0xFFFDEBD8),
            border: Color(0xFFF4D0AC),
            solid: Color(0xFFE08A3C),
          ),
        Stage.harvested => const TagColors(
            text: Color(0xFF4A3A8A),
            fill: Color(0xFFECE8F7),
            border: Color(0xFFD5CEEE),
            solid: Color(0xFF7A68C4),
          ),
      };
}

extension HealthColors on Health {
  TagColors get colors => switch (this) {
        Health.healthy => const TagColors(
            text: AppColors.forest,
            fill: AppColors.border,
            border: Color(0xFFBDD7C7),
            solid: Color(0xFF21A66B),
          ),
        Health.attention => const TagColors(
            text: Color(0xFF6E5100),
            fill: Color(0xFFFFF2C6),
            border: Color(0xFFEBDBAA),
            solid: Color(0xFFD9A400),
          ),
        Health.pest => const TagColors(
            text: AppColors.danger,
            fill: Color(0xFFF8E3DE),
            border: Color(0xFFEFCDC5),
            solid: AppColors.danger,
          ),
      };
}

/// Dashed border of the header card when a plant has no entries yet.
const noEntriesBorder = Color(0xFF9DB39F);

/// Border of a journal card on the list.
const cardBorder = Color(0xFFD6E6D8);

/// The grey ring on a card when the plant has no entries yet.
const emptyRingFill = Color(0xFFF1F6EE);
const emptyRingDash = Color(0x73386C5F); // muted at 45%

/// Figma: the dot on a form chip ("stage/*/dot"). A little different from
/// the solid colour of the stripe.
extension StageDot on Stage {
  Color get dot => switch (this) {
        Stage.seedling => const Color(0xFF7FB24A),
        Stage.vegetative => const Color(0xFF2F8F63),
        Stage.flowering => const Color(0xFFD2668F),
        Stage.fruiting => const Color(0xFFE08A36),
        Stage.harvested => const Color(0xFF7C68C4),
      };
}

/// Figma: "health/*/dot".
extension HealthDot on Health {
  Color get dot => switch (this) {
        Health.healthy => AppColors.primary,
        Health.attention => const Color(0xFFD9A300),
        Health.pest => AppColors.danger,
      };
}

/// Figma: Mobile / Filter pill. The stage pills use the tag colours, but
/// four of the borders are a little different.
extension StagePillBorder on Stage {
  Color get pillBorder => switch (this) {
        Stage.seedling => const Color(0xFFD1E4BA),
        Stage.vegetative => const Color(0xFFB5DCC9),
        Stage.flowering => colors.border,
        Stage.fruiting => const Color(0xFFF6D3B1),
        Stage.harvested => const Color(0xFFCFC8EA),
      };
}
