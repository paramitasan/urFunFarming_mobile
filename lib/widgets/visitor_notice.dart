// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: Visitor notice, the chip under the app bar while not logged in.
class VisitorNotice extends StatelessWidget {
  const VisitorNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
      decoration: ShapeDecoration(
        color: AppColors.navPressed,
        shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgIcon(
            'assets/icons/menu_profile.svg',
            size: 16,
            color: colors.onSurface,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Browsing as a visitor · view only',
              style: TextStyle(fontSize: 12.5, color: colors.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
