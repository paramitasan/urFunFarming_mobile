import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Filter option. One tickable row in the Filters sheet:
/// a checkbox, the stage or health dot, the name and how many plants
/// have it. Tapping anywhere on the row ticks or unticks it.
class FilterOption extends StatelessWidget {
  const FilterOption({
    super.key,
    required this.label,
    required this.dot,
    required this.count,
    required this.checked,
    required this.onChanged,
    this.divider = true,
  });

  final String label;
  final Color dot;
  final int count;
  final bool checked;
  final ValueChanged<bool> onChanged;

  /// The line under the row. Figma leaves it off the last row.
  final bool divider;

  // Figma: the empty checkbox's border.
  static const _boxBorder = Color(0xFF9DB39F);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      label: '$label, $count',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!checked),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            border: divider
                ? const Border(bottom: BorderSide(color: AppColors.border))
                : null,
          ),
          child: Row(
            children: [
              _checkbox(),
              const SizedBox(width: 10),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$count',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Ticked: green with a dark tick. Empty: white with a grey-green border.
  Widget _checkbox() {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: checked ? AppColors.primary : Colors.white,
        // Figma draws the 1.5 px border inside the 18 px box.
        border: checked ? null : Border.all(color: _boxBorder, width: 1.5),
        borderRadius: BorderRadius.circular(5),
      ),
      child:
          checked ? SvgPicture.asset('assets/icons/journal_check.svg') : null,
    );
  }
}
