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
  const FloatingNavBar({super.key, required this.entries, this.slim = false});

  final List<NavBarEntry> entries;

  /// A lower bar with each icon beside its label (the grower tools).
  final bool slim;

  static const _gap = 4.0;
  static const _border = 1.0;
  static const _compactPaddingX = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final paddingX =
        slim ? AppNavbar.toolsPillPaddingX : AppNavbar.pillPaddingX;
    // Room the icon takes beside each label.
    final beside = slim ? NavBarItem.slimIconSize + NavBarItem.slimGap : 0.0;
    return Container(
      height: slim ? AppNavbar.toolsHeight : AppNavbar.height,
      // The 1 px border counts as padding too.
      padding: EdgeInsets.symmetric(
        horizontal: (slim ? AppNavbar.toolsInset : AppNavbar.inset) - _border,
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
            var scaler = MediaQuery.textScalerOf(context);
            var widths = _contentWidths(context, scaler);
            final gaps = _gap * (entries.length - 1);
            if (_needed(widths, beside + 2 * paddingX) + gaps <=
                constraints.maxWidth) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final entry in entries)
                    NavBarItem(entry: entry, slim: slim),
                ],
              );
            }
            final room = constraints.maxWidth -
                gaps -
                entries.length * (2 * _compactPaddingX + beside);
            var labels = _needed(widths, 0);
            // Every label shrinks alike so none is cut off. Letter spacing
            // does not shrink, so one pass can fall short.
            for (var pass = 0; pass < 3 && labels > room; pass++) {
              scaler = TextScaler.linear(
                scaler.scale(100) / 100 * room / labels * 0.99,
              );
              widths = _contentWidths(context, scaler);
              labels = _needed(widths, 0);
            }
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: Row(
                children: [
                  for (final (i, entry) in entries.indexed) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    Expanded(
                      flex: ((widths[i] + beside + 2 * _compactPaddingX) * 100)
                          .round(),
                      child: NavBarItem(
                        entry: entry,
                        compact: true,
                        slim: slim,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<double> _contentWidths(BuildContext context, TextScaler scaler) {
    // Bold style, so selecting an item can't change the layout.
    final style =
        DefaultTextStyle.of(context).style.merge(AppText.navLabelActive);
    return [
      for (final entry in entries)
        _measure(context, entry.label, style, scaler),
    ];
  }

  double _measure(
    BuildContext context,
    String label,
    TextStyle style,
    TextScaler scaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    // Under the icon, an item is never narrower than the icon.
    return slim || width > NavBarItem.iconSize ? width : NavBarItem.iconSize;
  }

  /// The labels plus [extra] room for each one.
  double _needed(List<double> widths, double extra) {
    var needed = 0.0;
    for (final width in widths) {
      needed += width + extra;
    }
    return needed;
  }
}

/// Figma: Bottom nav / Item and Bottom nav / Tool (Default, Hover, Active).
class NavBarItem extends StatefulWidget {
  const NavBarItem({
    super.key,
    required this.entry,
    this.compact = false,
    this.slim = false,
  });

  final NavBarEntry entry;
  final bool compact;
  final bool slim;

  static const iconSize = 22.0;
  static const slimIconSize = 16.0;
  static const slimGap = 6.0;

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

    final slim = widget.slim;
    final text = Text(
      entry.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: label.copyWith(color: foreground),
    );
    final item = Semantics(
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
            height: slim ? AppNavbar.toolsPillHeight : AppNavbar.pillHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact
                    ? FloatingNavBar._compactPaddingX
                    : slim
                        ? AppNavbar.toolsPillPaddingX
                        : AppNavbar.pillPaddingX,
              ),
              child: slim
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgIcon(
                          entry.icon,
                          size: NavBarItem.slimIconSize,
                          color: foreground,
                        ),
                        const SizedBox(width: NavBarItem.slimGap),
                        Flexible(child: text),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgIcon(
                          entry.icon,
                          size: NavBarItem.iconSize,
                          color: foreground,
                        ),
                        text,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
    if (!slim) return item;
    // The slim pill is under 44 px, so the bar's full height takes the tap.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: entry.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppNavbar.toolsInset - FloatingNavBar._border,
        ),
        child: item,
      ),
    );
  }
}
