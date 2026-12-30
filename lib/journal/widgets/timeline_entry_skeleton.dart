// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/widgets/skeleton_block.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Timeline entry (loading). A grey entry card shown while
/// a plant's timeline loads: date, height, two tags, two lines of note
/// and a row of photos.
class TimelineEntrySkeleton extends StatelessWidget {
  const TimelineEntrySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      // In Figma the photo row runs past the bottom and gets cut off.
      clipBehavior: Clip.antiAlias,
      child: const SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(18), // Container already adds the border
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 110, height: 12, radius: 6),
            SizedBox(height: 12),
            SkeletonBlock(width: 100, height: 26, radius: 8),
            SizedBox(height: 12),
            Row(
              children: [
                SkeletonBlock(width: 64, height: 22, radius: 11),
                SizedBox(width: 6),
                SkeletonBlock(width: 72, height: 22, radius: 11),
              ],
            ),
            SizedBox(height: 12),
            SkeletonBlock(height: 11, radius: 5.5),
            SizedBox(height: 12),
            SkeletonBlock(width: 220, height: 11, radius: 5.5),
            SizedBox(height: 12),
            // On a narrow phone the last photo is cut off, like the real row.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  SkeletonBlock(width: 88, height: 66, radius: 10),
                  SizedBox(width: 6),
                  SkeletonBlock(width: 88, height: 66, radius: 10),
                  SizedBox(width: 6),
                  SkeletonBlock(width: 88, height: 66, radius: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
