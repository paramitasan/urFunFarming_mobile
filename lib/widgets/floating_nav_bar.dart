// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

class NavBarEntry {
  const NavBarEntry({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;
}

/// Figma: Bottom nav / Main and Bottom nav / Grower tools.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({super.key, required this.entries});

  final List<NavBarEntry> entries;

  static const _gap = 4.0;
  static const _border = 1.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: AppNavbar.height,
      // The 1 px border counts as padding too.
      padding: const EdgeInsets.symmetric(
        horizontal: AppNavbar.inset - _border,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colors.outlineVariant, width: _border),
        boxShadow: AppShadows.navbar,
      ),
      // Fixed height, so cap the text size like NavigationBar does.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.6,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final widths = _contentWidths(context);
            final hug = _fits(widths, constraints.maxWidth);
            return Row(
              mainAxisAlignment: hug
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                for (final (i, entry) in entries.indexed) ...[
                  if (i > 0 && !hug) const SizedBox(width: _gap),
                  if (hug)
                    NavBarItem(entry: entry)
                  else
                    Expanded(
                      flex: widths[i].ceil(),
                      child: NavBarItem(entry: entry, compact: true),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  List<double> _contentWidths(BuildContext context) {
    // Bold style, so selecting an item can't change the layout.
    final style =
        DefaultTextStyle.of(context).style.merge(AppText.navLabelActive);
    return [
      for (final entry in entries) _measure(context, entry.label, style),
    ];
  }

  double _measure(BuildContext context, String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width > NavBarItem.iconSize ? width : NavBarItem.iconSize;
  }

  bool _fits(List<double> widths, double maxWidth) {
    var needed = _gap * (widths.length - 1);
    for (final width in widths) {
      needed += width + 2 * AppNavbar.pillPaddingX;
    }
    return needed <= maxWidth;
  }
}

/// Figma: Bottom nav / Item (Default, Hover, Active).
class NavBarItem extends StatefulWidget {
  const NavBarItem({super.key, required this.entry, this.compact = false});

  final NavBarEntry entry;
  final bool compact;

  static const iconSize = 22.0;

  @override
  State<NavBarItem> createState() => _NavBarItemState();
}

class _NavBarItemState extends State<NavBarItem> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final entry = widget.entry;
    final selected = entry.selected;
    final highlighted = _hovered || _pressed || _focused;
    final fill = selected
        ? colors.secondaryContainer
        : highlighted
            ? AppColors.navPressed
            : Colors.transparent;
    final foreground =
        selected || highlighted ? colors.onSurface : colors.onSurfaceVariant;
    final label = selected ? AppText.navLabelActive : AppText.navLabelInactive;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: entry.onTap,
          onHover: (value) => setState(() => _hovered = value),
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          // Hover and press show as the pill fill, not an ink ripple.
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: SizedBox(
            height: AppNavbar.pillHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 6 : AppNavbar.pillPaddingX,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgIcon(
                    entry.icon,
                    size: NavBarItem.iconSize,
                    color: foreground,
                  ),
                  Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: label.copyWith(color: foreground),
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
