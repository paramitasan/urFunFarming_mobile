// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

class GardensCardLayout extends StatelessWidget {
  const GardensCardLayout({
    super.key,
    required this.imageUrl,
    required this.wideImageSize,
    required this.child,
  });

  final String? imageUrl;
  final Size wideImageSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final photoUrl = imageUrl;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 580;
        final photo = SizedBox(
          width: wide ? wideImageSize.width : double.infinity,
          height: wide ? wideImageSize.height : 140,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: ColoredBox(
              color: AppColors.gardens,
              child: photoUrl == null || photoUrl.isEmpty
                  ? const SizedBox.expand()
                  : Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      excludeFromSemantics: true,
                    ),
            ),
          ),
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            boxShadow: AppShadows.navbar,
          ),
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: EdgeInsets.all(wide ? 20 : 14),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        photo,
                        const SizedBox(width: 20),
                        Expanded(child: child)
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [photo, const SizedBox(height: 12), child],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class GardensCardHeading extends StatelessWidget {
  const GardensCardHeading({
    super.key,
    required this.title,
    required this.badge,
    this.onEdit,
    this.onDelete,
  });

  final String title;
  final Widget badge;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final edit = onEdit;
    final delete = onDelete;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.h3.copyWith(color: AppColors.forest),
          ),
        ),
        const SizedBox(width: 8),
        badge,
        if (edit != null || delete != null)
          PopupMenuButton<VoidCallback>(
            tooltip: 'More actions for $title',
            color: AppColors.surface,
            icon: const Icon(Icons.more_horiz, color: AppColors.forest),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              if (edit != null)
                PopupMenuItem(value: edit, child: const Text('Edit')),
              if (delete != null)
                PopupMenuItem(
                  value: delete,
                  child: const Text('Delete',
                      style: TextStyle(color: AppColors.danger)),
                ),
            ],
          ),
      ],
    );
  }
}

class GardensCardBadge extends StatelessWidget {
  const GardensCardBadge({
    super.key,
    required this.label,
    required this.background,
    this.icon,
  });

  final String label;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: AppColors.forest),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                style: AppText.labelSmall.copyWith(color: AppColors.forest),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GardensCardMetadata extends StatelessWidget {
  const GardensCardMetadata(
      {super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label,
              style: AppText.small.copyWith(color: AppColors.muted)),
        ),
      ],
    );
  }
}

class GardensCardFooter extends StatelessWidget {
  const GardensCardFooter({
    super.key,
    required this.action,
    required this.itemName,
    required this.caption,
    required this.onPressed,
  });

  final String action;
  final String itemName;
  final String caption;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.forest,
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 44),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  action,
                  semanticsLabel: '$action, $itemName',
                  style: AppText.label,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward, size: 17),
            ],
          ),
        ),
        Text(caption, style: AppText.caption.copyWith(color: AppColors.muted)),
      ],
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String gardenMonthYear(DateTime date) =>
    '${_months[date.month - 1]} ${date.year}';

String gardenDateLabel(DateTime date) => '${date.day} ${gardenMonthYear(date)}';
