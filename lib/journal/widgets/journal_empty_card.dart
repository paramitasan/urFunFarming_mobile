// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: Mobile / Empty state. A card with an icon, a title, a message
/// and one button (none when [buttonLabel] is null, like for viewers). Used for no journals, no plants, no entries, and for
/// a load that failed (with Try again).
///
/// [plain] is the "search, no results" look: no card behind it, a white
/// icon circle and a little more room on top.
class JournalEmptyCard extends StatelessWidget {
  const JournalEmptyCard({
    super.key,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onPressed,
    this.icon = 'assets/icons/journal_sprout.svg',
    this.iconSize = 34,
    this.plain = false,
    this.iconWell,
    this.iconColor,
  });

  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final String icon;
  final double iconSize;
  final bool plain;

  /// Colour of the circle behind the icon, e.g. light red for an error.
  final Color? iconWell;

  /// Colour of the icon itself; by default it follows the icon theme.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, plain ? 40 : 32, 24, 28),
      decoration: plain
          ? null
          : BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconWell ??
                  (plain ? AppColors.surface : AppColors.background),
              shape: BoxShape.circle,
            ),
            child: SvgIcon(icon, size: iconSize, color: iconColor),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: AppColors.muted),
          ),
          if (buttonLabel case final label?) ...[
            const SizedBox(height: 18), // 12 gap + 6 above the button
            AppButton(label: label, onPressed: onPressed),
          ],
        ],
      ),
    );
  }
}
