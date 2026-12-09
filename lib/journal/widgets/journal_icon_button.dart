import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Icon button. A 36 px round button with an 18 px icon,
/// e.g. Manage next to the list title.
class JournalIconButton extends StatelessWidget {
  const JournalIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  /// Asset path of the icon.
  final String icon;

  /// Read out by screen readers, and shown on long press.
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.field)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: SvgPicture.asset(icon, width: 18, height: 18),
            ),
          ),
        ),
      ),
    );
  }
}
