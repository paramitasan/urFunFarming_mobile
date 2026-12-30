// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: the Plant journal's search row, used on every page. A round
/// field with a search icon on the left and, when the page has filters,
/// the filter button inside on the right.
class AppSearchField extends StatelessWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.onSearchTap,
    this.maxLength,
    this.onFilters,
    this.filterTooltip = 'Filters',
    this.filtersActive = false,
  });

  /// Owned by the page, so "Clear search" can empty the box.
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Makes the search icon a button. Null leaves it a plain icon.
  final VoidCallback? onSearchTap;

  /// Also shows a counter like "5/120" under the box.
  final int? maxLength;

  /// Null hides the filter button.
  final VoidCallback? onFilters;
  final String filterTooltip;

  /// Shows a small dot on the filter button.
  final bool filtersActive;

  @override
  Widget build(BuildContext context) {
    final maxLength = this.maxLength;
    final box = Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.field),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      // The hint goes away while typing, so screen readers get a label then.
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, child) => Semantics(
          label: controller.text.isEmpty ? null : hint,
          child: child,
        ),
        child: _content(context),
      ),
    );
    if (maxLength == null) return box;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [box, _counter(maxLength)],
    );
  }

  Widget _content(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _textField(),
              Align(
                alignment: Alignment.centerLeft,
                child: _searchIcon(IconTheme.of(context).color),
              ),
            ],
          ),
        ),
        if (onFilters != null) _filters(),
      ],
    );
  }

  /// Fills the box, also under the search icon, so a tap anywhere starts
  /// typing.
  Widget _textField() {
    const textStyle = TextStyle(fontSize: 13, color: AppColors.forest);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLength: maxLength,
      textInputAction: TextInputAction.search,
      style: textStyle,
      decoration: InputDecoration(
        border: InputBorder.none,
        // Left: room for the search icon (16 + 18 + 12). Bottom: Flutter
        // centers the text for 48 px, but the border takes 2 of them.
        contentPadding: EdgeInsets.only(
            left: 46, right: onFilters == null ? 16 : 0, bottom: 2),
        // The counter is under the box instead.
        counterText: '',
        hintText: hint,
        hintStyle: textStyle.copyWith(color: AppColors.muted),
      ),
    );
  }

  Widget _searchIcon(Color? color) {
    final icon =
        SvgIcon('assets/icons/journal_search.svg', size: 18, color: color);
    const space = EdgeInsets.only(left: 16, right: 12);
    if (onSearchTap == null) {
      // Lets the tap through to the text field.
      return IgnorePointer(child: Padding(padding: space, child: icon));
    }
    return IconButton(
      onPressed: onSearchTap,
      tooltip: 'Search',
      visualDensity: VisualDensity.standard,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      constraints: const BoxConstraints.tightFor(width: 46, height: 46),
      padding: space,
      icon: icon,
    );
  }

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: IconButton(
        onPressed: onFilters,
        tooltip: filterTooltip,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        padding: EdgeInsets.zero,
        icon: Badge(
          smallSize: 8,
          isLabelVisible: filtersActive,
          child: const SvgIcon(
            'assets/icons/journal_filter.svg',
            size: 20,
            color: AppColors.muted,
          ),
        ),
      ),
    );
  }

  Widget _counter(int maxLength) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 16),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Text(
          '${controller.text.characters.length}/$maxLength',
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ),
    );
  }
}
