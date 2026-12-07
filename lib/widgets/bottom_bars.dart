// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';

/// The floating bars over the bottom of the page.
class BottomBars extends StatelessWidget {
  const BottomBars({
    super.key,
    required this.current,
    required this.onSelect,
    required this.showTools,
    this.hidden = false,
  });

  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;
  final bool showTools;

  /// Hides the top bar: the grower tools, or the main bar when it is alone.
  final bool hidden;

  static const _gap = 8.0;
  static const _slide = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    // A screen reader user always keeps the bars.
    final hide = hidden && !MediaQuery.accessibleNavigationOf(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showTools) ...[
              _Hideable(
                key: const ValueKey('tools'),
                hidden: hide,
                child: GrowerToolsBar(current: current, onSelect: onSelect),
              ),
              const SizedBox(height: _gap),
            ],
            // Keyed, so the main bar keeps its state when the tools come
            // and go.
            _Hideable(
              key: const ValueKey('main'),
              hidden: hide && !showTools,
              child: MainNavBar(current: current, onSelect: onSelect),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slides [child] down and fades it out while [hidden].
class _Hideable extends StatelessWidget {
  const _Hideable({super.key, required this.hidden, required this.child});

  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: hidden,
      child: ExcludeSemantics(
        excluding: hidden,
        child: AnimatedSlide(
          offset: hidden ? const Offset(0, 1) : Offset.zero,
          duration: BottomBars._slide,
          child: AnimatedOpacity(
            opacity: hidden ? 0 : 1,
            duration: BottomBars._slide,
            child: child,
          ),
        ),
      ),
    );
  }
}
