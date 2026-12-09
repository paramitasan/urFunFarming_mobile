import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/stage_ring.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Journal card. One plant on the list, showing its
/// latest entry: stage ring, name and garden, stage and health, height,
/// date and time, and whether the journal is public. While managing, the
/// chevron makes way for a Public/Private button and a delete button.
class JournalCard extends StatelessWidget {
  const JournalCard({
    super.key,
    required this.plant,
    required this.onTap,
    this.managing = false,
    this.onVisibility,
    this.onDelete,
  });

  final JournalPlant plant;
  final VoidCallback onTap;

  /// Figma: Journal card, managing.
  final bool managing;

  /// Null while the change is being sent, so it can't be tapped twice.
  final VoidCallback? onVisibility;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final latest = plant.latestEntry;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // While managing, only the two buttons do something.
        onTap: managing ? null : onTap,
        child: Padding(
          // Figma's padding plus the 1 px border.
          padding: const EdgeInsets.fromLTRB(13, 13, 9, 13),
          child: Row(
            children: [
              if (latest == null)
                const EmptyStageRing()
              else
                StageRing(stage: latest.stage, health: latest.health),
              SizedBox(width: managing ? 8 : 10),
              Expanded(
                // Figma's "normal" line height for Poppins is 1.5.
                child: DefaultTextStyle.merge(
                  style: const TextStyle(height: 1.5),
                  child: _info(latest),
                ),
              ),
              if (managing) ...[
                const SizedBox(width: 8),
                _VisibilityButton(
                  name: plant.name,
                  isPublic: plant.isPublic,
                  onPressed: onVisibility,
                ),
                const SizedBox(width: 8),
                _DeleteButton(name: plant.name, onPressed: onDelete),
              ] else ...[
                const SizedBox(width: 10),
                SvgPicture.asset(
                  'assets/icons/journal_chevron.svg',
                  width: 20,
                  height: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(JournalEntry? latest) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name first; the garden gets cut with "..." when space runs out.
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: plant.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              const WidgetSpan(child: SizedBox(width: 6)),
              TextSpan(
                text: '· ${plant.gardenName}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        if (latest == null)
          const Text(
            'No entries yet',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          )
        else
          _StageAndHealth(latest),
        const SizedBox(height: 4),
        // Wrap so the facts go to a second line on very narrow phones.
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (latest != null) ...[
              _Fact(
                icon: 'ruler',
                iconSize: 15,
                text: heightText(latest.heightCm),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              _Fact(
                icon: 'clock',
                text: '${shortDate(latest.date)} · ${timeText(latest.time)}',
              ),
            ],
            // While managing, the round button shows it instead.
            if (!managing)
              _Fact(
                icon: plant.isPublic ? 'world' : 'lock',
                text: plant.isPublic ? 'Public' : 'Private',
              ),
          ],
        ),
      ],
    );
  }
}

/// "Fruiting · Healthy", each word in its own tag colour.
class _StageAndHealth extends StatelessWidget {
  const _StageAndHealth(this.entry);

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        children: [
          TextSpan(
            text: entry.stage.label,
            style: TextStyle(color: entry.stage.colors.text),
          ),
          const TextSpan(
            text: ' · ',
            style: TextStyle(
              fontWeight: FontWeight.w400,
              color: AppColors.muted,
            ),
          ),
          TextSpan(
            text: entry.health.label,
            style: TextStyle(color: entry.health.colors.text),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A small icon with text, e.g. the clock and "24 Oct · 07.30".
class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.text,
    this.iconSize = 13,
    this.style = const TextStyle(fontSize: 12, color: AppColors.muted),
  });

  final String icon;
  final String text;
  final double iconSize;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/icons/journal_$icon.svg',
          width: iconSize,
          height: iconSize,
        ),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }
}

/// Figma: Mobile / Visibility button. A globe on green when public, a lock
/// on grey when private. Tapping switches it.
class _VisibilityButton extends StatelessWidget {
  const _VisibilityButton({
    required this.name,
    required this.isPublic,
    required this.onPressed,
  });

  final String name;
  final bool isPublic;
  final VoidCallback? onPressed;

  // Figma: the private button's grey.
  static const _privateFill = Color(0xFFEEF2EE);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPublic
          ? '$name is public. Make it private'
          : '$name is '
              'private. Make it public',
      excludeSemantics: true,
      child: Material(
        color: isPublic ? AppColors.border : _privateFill,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: SvgPicture.asset(
                isPublic
                    ? 'assets/icons/journal_manage_world.svg'
                    : 'assets/icons/journal_manage_lock.svg',
                width: 18,
                height: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma: Mobile / Delete button. A red trash in a white circle with a
/// light red border.
class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.name, required this.onPressed});

  final String name;
  final VoidCallback? onPressed;

  // Figma: the delete button's border.
  static const _border = Color(0xFFE9C3B9);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Delete $name journal',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: _border)),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 36,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/journal_manage_trash.svg',
                width: 18,
                height: 18,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
