import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

enum JournalButtonStyle { primary, ghost, danger }

/// Figma: the form's Cancel, Save and Delete. A 44 px pill with a 13
/// semibold label. Primary is green, ghost is white with a dark green
/// border, danger is red with white text.
class JournalButton extends StatelessWidget {
  const JournalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = JournalButtonStyle.primary,
    this.icon,
  });

  final String label;

  /// Null shows the button faded and not tappable, e.g. while saving.
  final VoidCallback? onPressed;
  final JournalButtonStyle style;

  /// A 16 px icon before the label, e.g. the trash on Delete.
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final ghost = style == JournalButtonStyle.ghost;
    final (fill, text) = switch (style) {
      JournalButtonStyle.primary => (AppColors.primary, AppColors.onPrimary),
      JournalButtonStyle.ghost => (AppColors.surface, AppColors.forest),
      JournalButtonStyle.danger => (AppColors.danger, AppColors.surface),
    };
    final icon = this.icon;
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: fill,
        shape: StadiumBorder(
          side: ghost
              ? const BorderSide(color: AppColors.forest, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    SvgPicture.asset(icon, width: 16, height: 16),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: text,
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
