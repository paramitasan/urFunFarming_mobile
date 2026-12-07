// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Market / Listing card. Photo, title, place, price and a button.
class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.listing, required this.onView});

  final Harvest listing;
  final VoidCallback onView;

  static const width = 169.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = listing.value('title');
    final photo = listing.value('image_url');
    return _CardFrame(
      top: [
        _Photo(
          child: photo.isEmpty
              ? null
              : Image.network(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.label.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 2),
        Text(
          '${listing.value('area')}, ${listing.value('city')}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.caption.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          priceLine(listing),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.label.copyWith(color: colors.onSurface),
        ),
      ],
      bottom: OutlinedButton(
        onPressed: onView,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: const StadiumBorder(),
          side: BorderSide(color: colors.outline, width: 1.5),
          foregroundColor: colors.onSurface,
          // Merged so the label keeps the theme's Poppins.
          textStyle:
              Theme.of(context).textTheme.labelLarge!.merge(AppText.button),
        ),
        child: Text('View listing', semanticsLabel: 'View listing, $title'),
      ),
    );
  }
}

/// Grey stand-in with the card's shape while listings load.
class ListingCardPlaceholder extends StatelessWidget {
  const ListingCardPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
        );
    return ExcludeSemantics(
      child: _CardFrame(
        top: [
          const _Photo(),
          const SizedBox(height: 8),
          bar(110, 21),
          const SizedBox(height: 2),
          bar(80, 19),
          const SizedBox(height: 2),
          bar(95, 21),
        ],
        bottom: bar(double.infinity, 44),
      ),
    );
  }
}

/// Pins [bottom] to the end when a row of cards stretches them to one height.
class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.top, required this.bottom});

  final List<Widget> top;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: ListingCard.width,
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          side: BorderSide(color: colors.outlineVariant),
        ),
        child: Padding(
          // 10 px inside the 1 px border, as in Figma.
          padding: const EdgeInsets.all(11),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...top, const SizedBox(height: 8)],
              ),
              bottom,
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: SizedBox(
        height: 96,
        child: ColoredBox(color: AppColors.border, child: child),
      ),
    );
  }
}
