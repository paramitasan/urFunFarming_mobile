import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Active filters. A pill for each filter that is on, in a row
/// that scrolls sideways. With two or more, "Clear all" sits on the
/// right after a thin line.
class ActiveFilters extends StatelessWidget {
  const ActiveFilters({super.key});

  // Figma: the thin line before "Clear all".
  static const _divider = Color(0xFFC9DCCD);

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final pills = [
      if (journal.plantFilter != null)
        _Pill(
          label: journal.plantFilterName,
          fill: AppColors.surface,
          border: AppColors.border,
          text: AppColors.forest,
          onRemove: journal.removePlantFilter,
        ),
      // In the same order as the Filters sheet.
      for (final stage in Stage.values)
        if (journal.stages.contains(stage))
          _Pill(
            label: stage.label,
            fill: stage.colors.fill,
            border: stage.pillBorder,
            text: stage.colors.text,
            onRemove: () => journal.removeStage(stage),
          ),
      for (final health in Health.values)
        if (journal.healths.contains(health))
          _Pill(
            label: health.label,
            fill: health.colors.fill,
            border: health.colors.border,
            text: health.colors.text,
            onRemove: () => journal.removeHealth(health),
          ),
    ];
    if (pills.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 30,
      child: Row(
        children: [
          Expanded(
            child: Stack(
              children: [
                ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pills.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => pills[i],
                ),
                // Figma: Edge fade. Pills going past the edge fade into
                // the page.
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: 28,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.background.withAlpha(0),
                            AppColors.background,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (pills.length >= 2) ...[
            const SizedBox(width: 10),
            Container(width: 1, height: 22, color: _divider),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              child: InkWell(
                onTap: journal.clearFilters,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: const Text(
                  'Clear all',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.forest,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Figma: Mobile / Filter pill. The filter's name in its colours and a
/// × that removes it.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.fill,
    required this.border,
    required this.text,
    required this.onRemove,
  });

  final String label;
  final Color fill;
  final Color border;
  final Color text;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.only(left: 12, right: 5),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(width: 3),
          // Its own button, so it isn't read together with the name.
          Semantics(
            container: true,
            button: true,
            label: 'Remove $label filter',
            // Above the pill's colour, so the tap shade can be seen.
            child: Material(
              type: MaterialType.transparency,
              child: InkResponse(
                onTap: onRemove,
                radius: 16,
                child: SizedBox.square(
                  dimension: 22,
                  child: Center(
                    // Figma: the × in the pill's text colour at 75%.
                    child: SvgPicture.asset(
                      'assets/icons/journal_pill_x.svg',
                      width: 14,
                      height: 14,
                      colorFilter: ColorFilter.mode(
                        text.withAlpha(191),
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
