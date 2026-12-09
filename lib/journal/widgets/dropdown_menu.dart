import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// One row in a dropdown menu: what it stands for, its name and an
/// optional small grey part after it (the garden of a plant).
class MenuChoice<T> {
  const MenuChoice(this.value, this.label, {this.hint});

  final T value;
  final String label;
  final String? hint;
}

// Figma: Mobile / Menu option is 42 tall, the menu has 6 above and below.
const _rowHeight = 42.0;
const _padding = 6.0;

/// Opens a Figma "Menu" under the box that [anchor] belongs to, or above
/// it when there is no room below. Returns the tapped value, or null when
/// closed by tapping outside.
Future<T?> showDropdownMenu<T>({
  required BuildContext anchor,
  required List<MenuChoice<T>> choices,
  required T selected,
  double maxHeight = 279,
}) {
  final box = anchor.findRenderObject()! as RenderBox;
  final rect = box.localToGlobal(Offset.zero) & box.size;
  final screen = MediaQuery.sizeOf(anchor);
  final safeBottom = MediaQuery.paddingOf(anchor).bottom;
  final height =
      math.min(maxHeight, _padding * 2 + _rowHeight * choices.length);
  // Below the box with a 6 px gap if it fits, else above it.
  final fitsBelow = rect.bottom + 6 + height <= screen.height - safeBottom;
  final top = fitsBelow ? rect.bottom + 6 : rect.top - 6 - height;

  return showGeneralDialog<T>(
    context: anchor,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    // The sheet's dark area is already behind; the menu adds none.
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 120),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, __) => Stack(
      children: [
        Positioned(
          left: rect.left,
          width: rect.width,
          top: top,
          height: height,
          child: _Menu(choices: choices, selected: selected),
        ),
      ],
    ),
  );
}

class _Menu<T> extends StatefulWidget {
  const _Menu({required this.choices, required this.selected});

  final List<MenuChoice<T>> choices;
  final T selected;

  @override
  State<_Menu<T>> createState() => _MenuState<T>();
}

class _MenuState<T> extends State<_Menu<T>> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    // Opens scrolled so the chosen row can be seen.
    final index = widget.choices.indexWhere((c) => c.value == widget.selected);
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, (index - 4) * _rowHeight),
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29125233), // forest at 16%
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              ListView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(vertical: _padding),
                children: [
                  for (final choice in widget.choices)
                    _Row(
                      choice: choice,
                      selected: choice.value == widget.selected,
                    ),
                ],
              ),
              // Figma: only once the list is scrolled down, a fade at the
              // top and a scroll handle on the right.
              AnimatedBuilder(
                animation: _scroll,
                builder: (context, _) => _scrolledDown()
                    ? const _TopFade()
                    : const SizedBox.shrink(),
              ),
              Positioned(
                right: 6,
                top: 7,
                bottom: 9,
                width: 10,
                child: AnimatedBuilder(
                  animation: _scroll,
                  builder: (context, _) => _scrolledDown()
                      ? _ScrollHandle(_scroll.position)
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _scrolledDown() => _scroll.hasClients && _scroll.offset > 0;
}

/// Figma: Mobile / Menu option. The chosen one is light green and bold
/// with a green tick.
class _Row<T> extends StatelessWidget {
  const _Row({required this.choice, required this.selected});

  final MenuChoice<T> choice;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final hint = choice.hint;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(choice.value),
        // Ink, not a Container colour, so the tap shade shows on the
        // chosen row too.
        child: Ink(
          height: _rowHeight,
          color: selected ? AppColors.navPressed : null,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              // One line: the name, then the garden in small grey. When it
              // is too long the end (the garden) gets cut with "...".
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: choice.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: AppColors.forest,
                        ),
                      ),
                      if (hint != null) ...[
                        const WidgetSpan(child: SizedBox(width: 6)),
                        TextSpan(
                          text: '· $hint',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                SvgPicture.asset(
                  'assets/icons/journal_menu_check.svg',
                  width: 18,
                  height: 18,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma: Top fade. The rows fade out under the top edge.
class _TopFade extends StatelessWidget {
  const _TopFade();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.surface, AppColors.surface.withAlpha(0)],
          ),
        ),
      ),
    );
  }
}

/// Figma: Mobile / Scroll handle. A pale track with a green handle whose
/// size and place follow how far the list is scrolled.
class _ScrollHandle extends StatelessWidget {
  const _ScrollHandle(this.position);

  final ScrollPosition position;

  static const _track = Color(0xFFEEF5E8);
  static const _handle = Color(0xFF3F9F74);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final track = box.maxHeight;
        final view = position.viewportDimension;
        final all = position.maxScrollExtent + view;
        final height = math.max(24.0, track * view / all);
        final top = position.maxScrollExtent == 0
            ? 0.0
            : (track - height) * (position.pixels / position.maxScrollExtent);
        return IgnorePointer(
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 0,
                bottom: 0,
                child: Container(
                  width: 6,
                  decoration: BoxDecoration(
                    color: _track,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                top: top.clamp(0.0, track - height),
                child: Container(
                  width: 8,
                  height: height,
                  decoration: BoxDecoration(
                    color: _handle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
