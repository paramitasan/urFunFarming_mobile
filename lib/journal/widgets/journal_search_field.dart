// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: the list's search row. A round field with a search icon on the
/// left and the filter button inside on the right.
class JournalSearchField extends StatelessWidget {
  const JournalSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onFilters,
  });

  /// Owned by the list screen, so "Clear search" can empty the box.
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(fontSize: 13, color: AppColors.forest);
    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.field),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        children: [
          const SvgIcon('assets/icons/journal_search.svg', size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: textStyle,
              decoration: InputDecoration.collapsed(
                hintText: 'Search plants or notes...',
                hintStyle: textStyle.copyWith(color: AppColors.muted),
              ),
            ),
          ),
          IconButton(
            onPressed: onFilters,
            tooltip: 'Filters',
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            padding: EdgeInsets.zero,
            icon: const SvgIcon('assets/icons/journal_filter.svg', size: 20),
          ),
        ],
      ),
    );
  }
}
