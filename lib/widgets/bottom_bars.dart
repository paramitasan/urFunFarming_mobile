// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/grower_tools_bar.dart';
import 'package:urfunfarming_mobile/widgets/main_nav_bar.dart';

/// The floating bars with the fade behind them.
class BottomBars extends StatelessWidget {
  const BottomBars({
    super.key,
    required this.current,
    required this.onSelect,
    required this.showTools,
    this.toolsHidden = false,
  });

  final AppDestination current;
  final ValueChanged<AppDestination> onSelect;
  final bool showTools;

  /// Slides the grower tools behind the main bar while the page scrolls.
  final bool toolsHidden;

  /// The fade starts this far above the top bar.
  static const fadeHeight = 64.0;
  static const _gap = 8.0;
  static const _slide = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final hide = showTools && toolsHidden;
    return Stack(
      children: [
        Positioned.fill(
          // Only paints; taps go through to the page.
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: hide ? AppNavbar.toolsHeight + _gap : 0),
              duration: _slide,
              builder: (context, top, _) => CustomPaint(
                painter: BottomFadePainter(
                  color: Theme.of(context).colorScheme.surface,
                  top: top,
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, fadeHeight, 20, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showTools) ...[
                  IgnorePointer(
                    ignoring: hide,
                    child: ExcludeSemantics(
                      excluding: hide,
                      child: AnimatedSlide(
                        offset: hide ? const Offset(0, 1) : Offset.zero,
                        duration: _slide,
                        child: AnimatedOpacity(
                          opacity: hide ? 0 : 1,
                          duration: _slide,
                          child: GrowerToolsBar(
                            current: current,
                            onSelect: onSelect,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: _gap),
                ],
                MainNavBar(current: current, onSelect: onSelect),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Clear at the top, almost solid 8 px above the top bar, solid at the bottom.
class BottomFadePainter extends CustomPainter {
  const BottomFadePainter({required this.color, this.top = 0});

  final Color color;

  /// Where the fade starts, from the top of the bars area.
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(0, top, size.width, size.height);
    if (rect.height <= 0) return;
    final almost = ((BottomBars.fadeHeight - 8) / rect.height).clamp(0.0, 1.0);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(0), color.withAlpha(240), color],
        stops: [0, almost, 1],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(BottomFadePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.top != top;
}
