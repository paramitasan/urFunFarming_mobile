// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Stage picker. Pick exactly one growth stage.
class StagePicker extends StatelessWidget {
  const StagePicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Stage selected;
  final ValueChanged<Stage> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final stage in Stage.values)
          FormChip(
            label: stage.label,
            dot: stage.dot,
            selected: stage == selected,
            onTap: () => onSelected(stage),
          ),
      ],
    );
  }
}

/// Figma: Health picker. Pick exactly one plant health.
class HealthPicker extends StatelessWidget {
  const HealthPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final Health selected;
  final ValueChanged<Health> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final health in Health.values)
          FormChip(
            label: health.label,
            dot: health.dot,
            selected: health == selected,
            onTap: () => onSelected(health),
          ),
      ],
    );
  }
}

/// Figma: Form chip. A 44 px pill with a coloured dot and a label. The
/// picked one gets a light green fill and a thick green border.
class FormChip extends StatelessWidget {
  const FormChip({
    super.key,
    required this.label,
    required this.dot,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color dot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Material draws the border inside the pill, so picking a chip does
    // not change its size, like in Figma.
    final shape = StadiumBorder(
      side: selected
          ? const BorderSide(color: AppColors.primary, width: 2)
          : const BorderSide(color: AppColors.field),
    );
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? AppColors.border : AppColors.surface,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(color: dot, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
