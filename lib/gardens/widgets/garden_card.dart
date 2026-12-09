// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/theme.dart';

import 'gardens_card_layout.dart';

class GardenCard extends StatelessWidget {
  const GardenCard({
    super.key,
    required this.garden,
    required this.onOpen,
    this.ownerView = false,
    this.onEdit,
    this.onDelete,
  });

  final Garden garden;
  final VoidCallback onOpen;
  final bool ownerView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final grower = garden.owner.displayName;
    final count = garden.plantingCount;
    final caption = ownerView
        ? 'Added ${gardenDateLabel(garden.createdAt.toLocal())}'
        : '$grower · member since ${gardenMonthYear(garden.owner.memberSince)}';

    return GardensCardLayout(
      imageUrl: garden.imageUrl,
      wideImageSize: const Size(160, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GardensCardHeading(
            title: garden.name,
            badge: GardensCardBadge(
              label: garden.isPublic ? 'Public' : 'Private',
              icon: garden.isPublic ? Icons.public : Icons.lock_outline,
              background:
                  garden.isPublic ? AppColors.gardens : AppColors.navPressed,
            ),
            onEdit: ownerView ? onEdit : null,
            onDelete: ownerView ? onDelete : null,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              GardensCardMetadata(
                  icon: Icons.place_outlined, label: garden.location),
              GardensCardMetadata(
                icon: Icons.eco_outlined,
                label: count == 1 ? '1 plant' : '$count plants',
              ),
              if (!ownerView)
                GardensCardMetadata(
                    icon: Icons.person_outline, label: 'by $grower'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            garden.publicSummary.isEmpty
                ? garden.growingMethod
                : garden.publicSummary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(color: AppColors.muted),
          ),
          GardensCardFooter(
            action: 'View plants',
            itemName: garden.name,
            caption: caption,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}
