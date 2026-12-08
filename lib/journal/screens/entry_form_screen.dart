import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/choice_chips.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/stage_header.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · New entry for <plant>. The form for a new entry
/// on one plant's timeline.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, required this.detail});

  /// The plant the entry is for, with its entries so far.
  final PlantDetail detail;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  // A new entry starts at today and now, like the website.
  DateTime _date = jakartaDate();
  TimeOfDay _time = TimeOfDay.now();
  final _height = TextEditingController();
  final _observation = TextEditingController();

  // Like the website: the stage the plant was at last time, or seedling
  // for the first entry, and healthy.
  late Stage _stage = widget.detail.latest?.stage ?? Stage.seedling;
  Health _health = Health.healthy;

  @override
  void dispose() {
    _height.dispose();
    _observation.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // The same limits as the website: not before planting, not later
      // than today.
      firstDate: widget.detail.plant.plantingDate,
      lastDate: jakartaDate(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final plant = widget.detail.plant;
    final bars = MediaQuery.paddingOf(context).bottom;
    return ListView(
      // Scrolling hides the keyboard, so it never covers the fields.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 8, 20, bars + 40),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _BackLink(onTap: () => Navigator.of(context).maybePop()),
        ),
        const SizedBox(height: 14),
        StageHeader(
          // Same colour as the plant's page: its newest entry's stage.
          stage: widget.detail.latest?.stage,
          name: plant.name,
          gardenName: plant.gardenName,
          caption: 'New entry for',
        ),
        const SizedBox(height: 14),
        _FormCard(
          children: [
            const _RequiredNote(),
            _dateAndTime(),
            _heightField(),
            _ChipsBox(
              label: 'Growth stage',
              child: StagePicker(
                selected: _stage,
                onSelected: (stage) => setState(() => _stage = stage),
              ),
            ),
            _ChipsBox(
              label: 'Plant health',
              child: HealthPicker(
                selected: _health,
                onSelected: (health) => setState(() => _health = health),
              ),
            ),
            FieldBox(
              label: 'Observation',
              required: true,
              helper: 'Include what you did, like watering or pruning.',
              child: JournalTextField(
                controller: _observation,
                hint: 'What did you notice? New leaves, flowers, fruit, '
                    'pests, color changes...',
                multiline: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dateAndTime() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: FieldBox(
            label: 'Date',
            required: true,
            child: PickerField(
              icon: 'assets/icons/journal_calendar.svg',
              value: pickerDate(_date),
              semanticLabel: 'Date',
              onTap: _pickDate,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 112,
          child: FieldBox(
            label: 'Time',
            required: true,
            child: PickerField(
              icon: 'assets/icons/journal_time.svg',
              value: timeText(apiTime(_time.hour, _time.minute)),
              semanticLabel: 'Time',
              onTap: _pickTime,
            ),
          ),
        ),
      ],
    );
  }

  Widget _heightField() {
    final last = widget.detail.latest;
    return FieldBox(
      label: 'Height',
      required: true,
      // Figma: the last height helps to fill in the new one.
      helper: last == null ? null : 'Last time: ${heightText(last.heightCm)}',
      child: JournalTextField(
        controller: _height,
        hint: '0',
        suffix: 'cm',
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        // Only digits and one dot or comma.
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
      ),
    );
  }
}

/// A label over a row of chips. Figma keeps 6 px between them.
class _ChipsBox extends StatelessWidget {
  const _ChipsBox({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [FieldLabel(label), const SizedBox(height: 6), child],
    );
  }
}

/// Figma: Back link. An arrow and "Back", 44 px high to tap easily.
class _BackLink extends StatelessWidget {
  const _BackLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: SizedBox(
        height: 44,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/icons/journal_back.svg', width: 18),
            const SizedBox(width: 8),
            const Text(
              'Back',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma: Form card. White, rounded, with 20 px between its parts.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: cardBorder),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(height: 20),
            child,
          ],
        ],
      ),
    );
  }
}

/// "Fields marked * are required."
class _RequiredNote extends StatelessWidget {
  const _RequiredNote();

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        text: 'Fields marked ',
        children: [
          TextSpan(text: '*', style: TextStyle(color: AppColors.danger)),
          TextSpan(text: ' are required.'),
        ],
      ),
      style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted),
    );
  }
}
