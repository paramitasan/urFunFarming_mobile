import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';

/// Opens the delete confirm sheet. It runs [onDelete] itself and stays
/// open while it works, like the profile's "Delete account" sheet. True
/// when the delete went through; false when it was closed or cancelled.
Future<bool> showDeleteSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String buttonLabel,
  required Future<void> Function() onDelete,
}) async {
  final deleted = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.forest.withAlpha(115), // 45%
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (_) => DeleteSheet(
      title: title,
      message: message,
      buttonLabel: buttonLabel,
      onDelete: onDelete,
    ),
  );
  return deleted ?? false;
}

/// Figma: Delete entry, from the plant's page or from the edit form. The
/// wording follows the website's delete dialog. True when it was deleted.
Future<bool> showDeleteEntrySheet(BuildContext context, JournalEntry entry) {
  final journal = context.read<JournalProvider>();
  return showDeleteSheet(
    context,
    title: 'Delete this entry?',
    message: "This entry and its photos will be removed. This can't be "
        'undone.',
    buttonLabel: 'Delete entry',
    onDelete: () => journal.deleteEntry(entry),
  );
}

/// Figma: Delete journal. Asks before removing every entry of [plant].
/// Returns the server's message once it is deleted, or null when the
/// sheet was closed without deleting.
Future<String?> showDeleteJournalSheet(
  BuildContext context,
  JournalPlant plant,
) async {
  final journal = context.read<JournalProvider>();
  String? message;
  await showDeleteSheet(
    context,
    title: 'Delete this plant journal?',
    message: 'Every entry and photo in this journal will be removed. The '
        "plant itself stays in My gardens. This can't be undone.",
    buttonLabel: 'Delete journal',
    onDelete: () async => message = await journal.deleteJournal(plant.id),
  );
  return message;
}

/// Figma: Mobile / Delete sheet. A red trash, the question, what will be
/// removed, a red delete button and Cancel.
class DeleteSheet extends StatefulWidget {
  const DeleteSheet({
    super.key,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onDelete,
  });

  final String title;
  final String message;
  final String buttonLabel;
  final Future<void> Function() onDelete;

  @override
  State<DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<DeleteSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onDelete();
      if (mounted) Navigator.of(context).pop(true);
    } on MarketFailure catch (e) {
      // Stays open so it can be tried again.
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Figma leaves 34 below the buttons; more if the phone needs it.
    final bottom = math.max(34.0, MediaQuery.viewPaddingOf(context).bottom);
    final error = _error;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 10, 24, bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The strip you drag down to close the sheet.
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: const ShapeDecoration(
                color: AppColors.border,
                shape: StadiumBorder(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Not in Figma: why it failed, above the title. The sheet stays
          // open so it can be tried again.
          if (error != null) ...[
            AppAlert(error, error: true),
            const SizedBox(height: 14),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: SvgPicture.asset(
                  'assets/icons/journal_trash_large.svg',
                  width: 22,
                  height: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.5,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.message,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18), // 14 gap + 4 above the buttons
          AppButton(
            label: _busy ? 'Deleting…' : widget.buttonLabel,
            style: AppButtonStyle.danger,
            expand: true,
            onPressed: _busy ? null : _delete,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Cancel',
            style: AppButtonStyle.outline,
            expand: true,
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
