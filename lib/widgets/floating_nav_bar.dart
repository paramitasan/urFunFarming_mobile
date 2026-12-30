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

  /// With less room than this the bar shows nothing, as no label would fit.
  static const _minWidth = 120.0;

  /// On screens narrower than this the slim bar drops its icons, so the
  /// labels keep their size (the website's sub-nav does the same).
  static const _iconsFromWidth = 360.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final paddingX =
        slim ? AppNavbar.toolsPillPaddingX : AppNavbar.pillPaddingX;
    final icons = !slim || MediaQuery.sizeOf(context).width >= _iconsFromWidth;
    // Room the icon takes beside each label.
    final beside =
        slim && icons ? NavBarItem.slimIconSize + NavBarItem.slimGap : 0.0;
    return Container(
      height: slim ? AppNavbar.toolsHeight : AppNavbar.height,
      // The 1 px border counts as padding too.
      padding: EdgeInsets.symmetric(
        horizontal: (slim ? AppNavbar.toolsInset : AppNavbar.inset) - _border,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest.withAlpha(
          slim ? AppNavbar.toolsBackgroundAlpha : AppNavbar.backgroundAlpha,
        ),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: colors.outlineVariant, width: _border),
        boxShadow: AppShadows.navbar,
      ),
      // Fixed height, so cap the text size like NavigationBar does.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.6,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < _minWidth) {
              return const SizedBox.shrink();
            }
            var scaler = MediaQuery.textScalerOf(context);
            var widths = _contentWidths(context, scaler);
            final count = entries.length;
            final gaps = _gap * (count - 1);
            final fits = _needed(widths, beside + 2 * paddingX) + gaps <=
                constraints.maxWidth;
            if (!fits) {
              final room = constraints.maxWidth -
                  gaps -
                  count * (2 * _compactPaddingX + beside);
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
            }
            final extra = beside + 2 * (fits ? paddingX : _compactPaddingX);
            final needed = _needed(widths, extra);
            // When the items fit, the spare room goes between them; else
            // each item gets a share in line with its label.
            final share = fits ? 1.0 : (constraints.maxWidth - gaps) / needed;
            final gap = fits && count > 1
                ? (constraints.maxWidth - needed) / (count - 1)
                : _gap;
            final itemWidths = [
              for (final width in widths) (width + extra) * share
            ];
            final active = entries.indexWhere((entry) => entry.selected);
            var start = 0.0;
            for (var i = 0; i < active; i++) {
              start += itemWidths[i] + gap;
            }
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  _ActivePill(
                    start: active < 0 ? null : start,
                    width: active < 0 ? 0 : itemWidths[active],
                    height:
                        slim ? AppNavbar.toolsPillHeight : AppNavbar.pillHeight,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, entry) in entries.indexed) ...[
                        if (i > 0) SizedBox(width: gap),
                        SizedBox(
                          width: itemWidths[i],
                          child: NavBarItem(
                            entry: entry,
                            compact: !fits,
                            slim: slim,
                            showIcon: icons,
                          ),
                        ),
                      ],
                    ],
                  ),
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

/// The pale pill behind the active item. It slides when another item
/// becomes active.
class _ActivePill extends StatefulWidget {
  const _ActivePill({
    required this.start,
    required this.width,
    required this.height,
  });

  /// Null while no item is active.
  final double? start;
  final double width;
  final double height;

  static const _slide = Duration(milliseconds: 280);
  static const _fade = Duration(milliseconds: 150);

  @override
  State<_ActivePill> createState() => _ActivePillState();
}

class _ActivePillState extends State<_ActivePill> {
  late double _start = widget.start ?? 0;
  late double _width = widget.width;
  // Shown in place, not slid, when nothing was active before.
  bool _jump = true;

  @override
  void didUpdateWidget(_ActivePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    final start = widget.start;
    if (start != null) {
      _jump = oldWidget.start == null;
      _start = start;
      _width = widget.width;
    }
  }

  @override
  Widget build(BuildContext context) {
    final still = _jump || MediaQuery.disableAnimationsOf(context);
    return AnimatedPositionedDirectional(
      duration: still ? Duration.zero : _ActivePill._slide,
      curve: Curves.easeOutCubic,
      start: _start,
      width: _width,
      top: 0,
      bottom: 0,
      child: AnimatedOpacity(
        opacity: widget.start == null ? 0 : 1,
        duration: still ? Duration.zero : _ActivePill._fade,
        child: Center(
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma: Bottom nav / Item and Bottom nav / Tool (Default, Active).
class NavBarItem extends StatelessWidget {
  const NavBarItem({
    super.key,
    required this.entry,
    this.compact = false,
    this.slim = false,
    this.showIcon = true,
  });

  final NavBarEntry entry;
  final bool compact;
  final bool slim;

  /// False leaves a slim item with its label only.
  final bool showIcon;

  static const iconSize = 22.0;
  static const slimIconSize = 16.0;
  static const slimGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = entry.selected;
    final foreground = selected ? colors.onSurface : colors.onSurfaceVariant;
    final label = selected ? AppText.navLabelActive : AppText.navLabelInactive;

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
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: entry.onTap,
          // Only the sliding pill shows a tap; keyboard focus still gets a
          // fill so it can be seen.
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? AppColors.navPressed
                : Colors.transparent,
          ),
          child: SizedBox(
            height: slim ? AppNavbar.toolsPillHeight : AppNavbar.pillHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact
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
                        if (showIcon) ...[
                          SvgIcon(
                            entry.icon,
                            size: NavBarItem.slimIconSize,
                            color: foreground,
                          ),
                          const SizedBox(width: NavBarItem.slimGap),
                        ],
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
