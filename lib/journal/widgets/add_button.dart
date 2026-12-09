import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: the floating + (58 px, green, soft shadow). New journal on the
/// list, New entry on a plant's page.
class AddButton extends StatelessWidget {
  const AddButton({super.key, required this.label, required this.onPressed});

  /// Shown on long press and read out by screen readers.
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          // forest at 25%, 6 px down, 16 px blur
          boxShadow: [
            BoxShadow(
              color: Color(0x40125233),
              offset: Offset(0, 6),
              blurRadius: 16,
            ),
          ],
        ),
        child: Material(
          color: AppColors.primary,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 58,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/journal_plus.svg',
                  width: 26,
                  height: 26,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
