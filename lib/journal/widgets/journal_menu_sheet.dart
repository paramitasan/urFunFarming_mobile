import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// What the owner picked in the journal menu.
enum JournalMenuChoice { visibility, delete }

/// What the owner picked in an entry's menu.
enum EntryMenuChoice { edit, delete }

/// Opens the "..." menu of a journal. Returns null when it is closed by
/// dragging it down or tapping the dark area.
Future<JournalMenuChoice?> showJournalMenu(
  BuildContext context, {
  required String name,
  required bool isPublic,
}) {
  return _showSheet(
    context,
    JournalMenuSheet(name: name, isPublic: isPublic),
  );
}

/// Opens the "..." menu of one entry. Null when closed without a choice.
Future<EntryMenuChoice?> showEntryMenu(
  BuildContext context,
  JournalEntry entry,
) {
  return _showSheet(context, EntryMenuSheet(entry: entry));
}

Future<T?> _showSheet<T>(BuildContext context, Widget sheet) {
  return showModalBottomSheet<T>(
    context: context,
    // Over the whole app, so the bars are behind the dark area too.
    useRootNavigator: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.forest.withAlpha(115), // 45%
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => sheet,
  );
}

/// Figma: Journal sheet. The plant's name, Make private or Make public,
/// and Delete journal in red.
class JournalMenuSheet extends StatelessWidget {
  const JournalMenuSheet({
    super.key,
    required this.name,
    required this.isPublic,
  });

  final String name;
  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    return _MenuSheet(
      title: '$name journal',
      // The hint says how it is now, the label what the tap does.
      first: _SheetAction(
        icon: isPublic
            ? 'assets/icons/journal_sheet_lock.svg'
            : 'assets/icons/journal_sheet_world.svg',
        label: isPublic ? 'Make private' : 'Make public',
        hint: isPublic ? 'Now public' : 'Now private',
        onTap: () => Navigator.of(context).pop(JournalMenuChoice.visibility),
      ),
      last: _SheetAction(
        icon: 'assets/icons/journal_trash.svg',
        label: 'Delete journal',
        color: AppColors.danger,
        onTap: () => Navigator.of(context).pop(JournalMenuChoice.delete),
      ),
    );
  }
}

/// Figma: Entry sheet. Which entry it is, Edit entry, and Delete entry in
/// red.
class EntryMenuSheet extends StatelessWidget {
  const EntryMenuSheet({super.key, required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context) {
    return _MenuSheet(
      title: 'Entry from ${longDate(entry.date)} · ${timeText(entry.time)}',
      first: _SheetAction(
        icon: 'assets/icons/journal_pencil.svg',
        label: 'Edit entry',
        onTap: () => Navigator.of(context).pop(EntryMenuChoice.edit),
      ),
      last: _SheetAction(
        icon: 'assets/icons/journal_trash.svg',
        label: 'Delete entry',
        color: AppColors.danger,
        onTap: () => Navigator.of(context).pop(EntryMenuChoice.delete),
      ),
    );
  }
}

/// The layout both menus share: the drag strip, a title, one row, a
/// divider and the red row.
class _MenuSheet extends StatelessWidget {
  const _MenuSheet({
    required this.title,
    required this.first,
    required this.last,
  });

  final String title;
  final Widget first;
  final Widget last;

  @override
  Widget build(BuildContext context) {
    // Figma leaves 34 below the last row; more if the phone needs it.
    final bottom = math.max(34.0, MediaQuery.viewPaddingOf(context).bottom);
    return Padding(
      padding: EdgeInsets.only(top: 10, bottom: bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The strip you drag down to close the sheet.
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                  color: AppColors.forest,
                ),
              ),
            ),
          ),
          first,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
          last,
        ],
      ),
    );
  }
}

/// Figma: Mobile / Sheet action. One 52 px row of a menu sheet.
class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.color = AppColors.forest,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final String? hint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final hint = this.hint;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              // The icon files already have the right colour.
              SvgPicture.asset(icon, width: 20, height: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              if (hint != null) ...[
                const SizedBox(width: 12),
                Text(
                  hint,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
