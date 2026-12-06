// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Data for one home tile.
class HomeTileItem {
  const HomeTileItem({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.destination,
  });

  final String name;
  final String description;

  /// SVG asset path, e.g. 'assets/icons/tile_market.svg'.
  final String icon;

  /// Background of the rounded-square icon chip.
  final Color color;

  /// Where the shell goes when the tile is tapped.
  final AppDestination destination;
}

/// A white module card: coloured icon chip, title and a short description.
///
/// Figma: Parts / Home / Tile. Content sits at the top; the row of tiles
/// decides the height (see the tile sections on Home).
class HomeTile extends StatelessWidget {
  const HomeTile({super.key, required this.item, required this.onTap});

  final HomeTileItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: SvgIcon(item.icon, size: 22, color: colors.onSurface),
              ),
              const SizedBox(height: 10),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.labelSmall.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
