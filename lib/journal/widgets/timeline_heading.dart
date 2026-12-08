import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Timeline heading. "Timeline" and, when there are entries, the
/// "Newest first" button that flips the order, like on the website.
class TimelineHeading extends StatelessWidget {
  const TimelineHeading({
    super.key,
    required this.oldestFirst,
    required this.onToggle,
  });

  final bool oldestFirst;

  /// Null hides the sort button (no entries to sort) and makes the row
  /// shorter.
  final VoidCallback? onToggle;

  // Figma: the sort text and icon colour.
  static const _sortColor = Color(0xFF17714A);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        // Figma: 36 with the sort button, just the title's 22 without.
        height: onToggle == null ? 22 : 36,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Timeline',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: AppColors.forest,
              ),
            ),
            if (onToggle != null)
              InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: Row(
                    children: [
                      // Oldest first: the same icon upside down, so the
                      // arrow points up.
                      Transform.flip(
                        flipY: oldestFirst,
                        child: SvgPicture.asset(
                          'assets/icons/journal_sort.svg',
                          width: 18,
                          height: 18,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        oldestFirst ? 'Oldest first' : 'Newest first',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _sortColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
