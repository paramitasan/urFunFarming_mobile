// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Stage tag. A small pill in the stage's colours.
class StageTag extends StatelessWidget {
  const StageTag(this.stage, {super.key});

  final Stage stage;

  @override
  Widget build(BuildContext context) {
    return _Tag(colors: stage.colors, label: stage.label);
  }
}

/// Figma: Mobile / Health tag. Like the stage tag, with a dot in front.
class HealthTag extends StatelessWidget {
  const HealthTag(this.health, {super.key});

  final Health health;

  @override
  Widget build(BuildContext context) {
    return _Tag(colors: health.colors, label: health.label, dot: true);
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.colors, required this.label, this.dot = false});

  final TagColors colors;
  final String label;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.fill,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.text,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 16 / 11,
              color: colors.text,
            ),
          ),
        ],
      ),
    );
  }
}
