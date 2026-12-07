// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: Top bar / Back. A round back button for pages pushed on top of
/// the app.
class BackTopBar extends StatelessWidget implements PreferredSizeWidget {
  const BackTopBar({super.key});

  static const height = 56.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              button: true,
              label: 'Back',
              excludeSemantics: true,
              child: Material(
                color: colors.surfaceContainerLowest,
                shape: CircleBorder(
                  side: BorderSide(color: colors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: SizedBox.square(
                    // 40 in Figma, grown to the 44 px tap size.
                    dimension: 44,
                    child: Center(
                      child: SvgIcon(
                        'assets/icons/back.svg',
                        size: 22,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
