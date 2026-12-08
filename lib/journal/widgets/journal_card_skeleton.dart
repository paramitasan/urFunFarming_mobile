// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/widgets/skeleton_block.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Journal card (loading). A grey card in the shape of a
/// journal card, shown while the list loads.
class JournalCardSkeleton extends StatelessWidget {
  const JournalCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 95,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          SkeletonBlock(width: 44, height: 44, radius: 22),
          SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBlock(width: 150, height: 14, radius: 6),
              SizedBox(height: 8),
              SkeletonBlock(width: 110, height: 11, radius: 5.5),
              SizedBox(height: 8),
              SkeletonBlock(width: 170, height: 11, radius: 5.5),
            ],
          ),
        ],
      ),
    );
  }
}
