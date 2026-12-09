import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Visibility picker. Two cards side by side, Private and Public;
/// the chosen one is light green with a green border.
class VisibilityPicker extends StatelessWidget {
  const VisibilityPicker({
    super.key,
    required this.isPublic,
    required this.onChanged,
  });

  final bool isPublic;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Option(
            label: 'Private',
            icon: 'assets/icons/journal_option_lock.svg',
            selected: !isPublic,
            onTap: () => onChanged(false),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: _Option(
            label: 'Public',
            icon: 'assets/icons/journal_option_globe.svg',
            selected: isPublic,
            onTap: () => onChanged(true),
          ),
        ),
      ],
    );
  }
}

/// Figma: Visibility option. One card with an icon and its name.
class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? AppColors.border : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected
              ? const BorderSide(color: AppColors.primary, width: 2)
              : const BorderSide(color: AppColors.field),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            // Figma's padding plus the border, which Material does not add.
            padding: EdgeInsets.symmetric(
              horizontal: 16 + (selected ? 2 : 1),
              vertical: 14 + (selected ? 2 : 1),
            ),
            child: Row(
              children: [
                SvgPicture.asset(icon, width: 20, height: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
