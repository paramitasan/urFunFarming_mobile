// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

enum JournalButtonStyle { primary, ghost }

/// Figma: the form's Cancel and Save. A 44 px pill with a 13 semibold
/// label. Primary is green; ghost is white with a dark green border.
class JournalButton extends StatelessWidget {
  const JournalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = JournalButtonStyle.primary,
  });

  final String label;

  /// Null shows the button faded and not tappable, e.g. while saving.
  final VoidCallback? onPressed;
  final JournalButtonStyle style;

  @override
  Widget build(BuildContext context) {
    final primary = style == JournalButtonStyle.primary;
    final fill = primary ? AppColors.primary : AppColors.surface;
    final text = primary ? AppColors.onPrimary : AppColors.forest;
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: fill,
        shape: StadiumBorder(
          side: primary
              ? BorderSide.none
              : const BorderSide(color: AppColors.forest, width: 1.5),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    color: text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
