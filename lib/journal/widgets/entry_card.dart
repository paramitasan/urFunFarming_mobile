import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_tags.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_slot.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_viewer.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Timeline entry. One entry on a plant's timeline: a
/// stripe in the stage colour, the date and time, the height and how much
/// it changed, the stage and health tags and the note.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.entry,
    required this.previous,
    this.onMenu,
    this.onPhoto,
  });

  final JournalEntry entry;

  /// The entry just before this one in time, to show the height change.
  /// Null for the first entry.
  final JournalEntry? previous;

  /// Opens the photo viewer at the tapped photo.
  final ValueChanged<int>? onPhoto;

  /// Opens the entry menu. Null hides the button (not the owner).
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: cardBorder),
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            // Figma's padding; Container already adds the 1 px border.
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                const SizedBox(height: 12),
                _heightRow(),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [StageTag(entry.stage), HealthTag(entry.health)],
                ),
                const SizedBox(height: 12),
                Text(
                  entry.observation,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    color: AppColors.forest,
                  ),
                ),
                // Figma: photos are optional; with none the card ends
                // after the note. Up to 5 sit in one row you swipe.
                if (entry.photos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (i, photo) in entry.photos.indexed) ...[
                          if (i > 0) const SizedBox(width: 6),
                          GestureDetector(
                            onTap: onPhoto == null ? null : () => onPhoto!(i),
                            child: Hero(
                              tag: photoHeroTag(entry.id, i),
                              child: PhotoSlot(
                                src: photo.src,
                                label: 'Photo ${i + 1}',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Figma: Stripe, 5 px of stage colour down the left edge.
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5, // over the left border, like Figma
            child: ColoredBox(color: entry.stage.colors.solid),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 39,
            child: Row(
              children: [
                Text(
                  longDate(entry.date),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '· ${timeText(entry.time)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
        if (onMenu != null)
          Semantics(
            button: true,
            label: 'Entry menu',
            // Above the card's white, so the tap shade can be seen.
            child: Material(
              type: MaterialType.transparency,
              child: InkResponse(
                onTap: onMenu,
                radius: 20,
                child: SizedBox.square(
                  dimension: 36,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SvgPicture.asset(
                      'assets/icons/journal_dots_vertical.svg',
                      width: 20,
                      height: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _heightRow() {
    final previous = this.previous;
    return Row(
      children: [
        Text(
          heightText(entry.heightCm),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.5, // Figma's "normal" line height for Poppins
            color: AppColors.forest,
          ),
        ),
        const SizedBox(width: 8),
        if (previous == null)
          const Text(
            'First entry',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          )
        else
          _ChangePill(entry.heightCm - previous.heightCm),
      ],
    );
  }
}

/// Figma: Mobile / Change pill. How much the plant changed since the entry
/// before: green "↑ 7 cm" when taller, grey "↓ 5 cm" when shorter (after
/// pruning or harvest, so not an error) and grey "±0 cm" when the same.
class _ChangePill extends StatelessWidget {
  const _ChangePill(this.change);

  final double change;

  static const _green = Color(0xFF17714A);
  static const _greyFill = Color(0xFFECEFE9);

  @override
  Widget build(BuildContext context) {
    // Rounded like the text, so a tiny change counts as the same height.
    final shown = double.parse(change.toStringAsFixed(2));
    final taller = shown > 0;
    final shorter = shown < 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 2, 9, 2),
      decoration: BoxDecoration(
        color: taller ? AppColors.border : _greyFill,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (shown != 0) ...[
            SvgPicture.asset(
              shorter
                  ? 'assets/icons/journal_arrow_down.svg'
                  : 'assets/icons/journal_arrow_up.svg',
              width: 13,
              height: 13,
            ),
            const SizedBox(width: 2),
          ],
          Text(
            shown == 0 ? '±0 cm' : '${cmNumber(shown.abs())} cm',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: taller ? _green : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
