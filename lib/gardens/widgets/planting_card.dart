// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/theme.dart';

import 'gardens_card_layout.dart';

class PlantingCard extends StatelessWidget {
  const PlantingCard({
    super.key,
    required this.planting,
    required this.onOpenJournal,
    this.ownerView = false,
    this.onEdit,
    this.onDelete,
  });

  final Planting planting;
  final VoidCallback onOpenJournal;
  final bool ownerView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final entryCount =
        ownerView || planting.journalIsPublic ? planting.journalEntryCount : 0;
    final journalStatus = switch (entryCount) {
      0 => 'No journal yet',
      1 => '1 entry',
      _ => '$entryCount entries',
    };

    return GardensCardLayout(
      imageUrl: planting.imageUrl,
      wideImageSize: const Size(120, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GardensCardHeading(
            title: planting.displayName,
            badge: GardensCardBadge(
              label: 'Day ${planting.dayNumber}',
              background: const Color(0xFFC3EFDC),
            ),
            onEdit: ownerView ? onEdit : null,
            onDelete: ownerView ? onDelete : null,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (planting.name.isNotEmpty)
                GardensCardMetadata(
                    icon: Icons.eco_outlined, label: planting.crop),
              GardensCardMetadata(
                icon: Icons.calendar_today_outlined,
                label: 'Planted ${gardenDateLabel(planting.plantingDate)}',
              ),
              GardensCardBadge(
                  label: planting.method, background: AppColors.navPressed),
            ],
          ),
          GardensCardFooter(
            action: 'Open journal',
            itemName: planting.displayName,
            caption: journalStatus,
            onPressed: onOpenJournal,
          ),
        ],
      ),
    );
  }
}
