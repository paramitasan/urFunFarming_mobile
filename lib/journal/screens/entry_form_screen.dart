import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/choice_chips.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/photos_field.dart';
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

  // The photo links added so far.
  final List<String> _photos = [];

  // One message per field, keyed like the API, from our checks or from
  // the server. The banner is for the form as a whole.
  Map<String, String> _errors = {};
  String? _banner;
  bool _saving = false;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _height.dispose();
    _observation.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _apiTime => apiTime(_time.hour, _time.minute);

  Future<void> _save() async {
    // First the website's rules here, so most mistakes need no request.
    final errors = validateEntry(
      date: _date,
      time: _apiTime,
      height: _height.text,
      observation: _observation.text,
      plantingDate: widget.detail.plant.plantingDate,
      photoCount: _photos.length,
    );
    if (errors.isNotEmpty) {
      final empty = errors.containsValue(heightRequired) ||
          errors.containsValue(observationRequired);
      return _showErrors(
        errors,
        empty
            ? 'Some required fields are empty. Fill them in to save this '
                'entry.'
            : null,
      );
    }

    setState(() => _saving = true);
    final journal = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await journal.createEntry(
        plantId: widget.detail.plant.id,
        date: _date,
        time: _apiTime,
        heightCm: parseHeight(_height.text)!,
        stage: _stage,
        health: _health,
        observation: _observation.text,
        photoUrls: _photos,
      );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Entry saved.')));
    } on FormFailure catch (e) {
      // The server's messages go under the same fields as ours. Anything
      // not about one field goes in the banner.
      final fields = {
        for (final key in e.fields.keys)
          if (_fieldKeys.contains(key)) key: e[key]!,
      };
      final other = [
        for (final MapEntry(:key, :value) in e.fields.entries)
          if (!_fieldKeys.contains(key)) ...value,
      ];
      _showErrors(fields, other.isEmpty ? null : other.join(' '));
    } on MarketFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
    if (mounted) setState(() => _saving = false);
  }

  // The fields that show their own message.
  static const _fieldKeys = {
    'date',
    'time',
    'height_cm',
    'stage',
    'health',
    'observation',
    'photo_urls',
  };

  void _showErrors(Map<String, String> errors, String? banner) {
    if (!mounted) return;
    setState(() {
      _errors = errors;
      _banner = banner;
    });
    // Back to the top, where the banner and the first fields are.
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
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
    final banner = _banner;
    return ListView(
      controller: _scroll,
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
            if (banner != null) FormErrorBanner(banner),
            const _RequiredNote(),
            _dateAndTime(),
            _heightField(),
            FieldBox(
              label: 'Growth stage',
              error: _errors['stage'],
              child: StagePicker(
                selected: _stage,
                onSelected: (stage) => setState(() => _stage = stage),
              ),
            ),
            FieldBox(
              label: 'Plant health',
              error: _errors['health'],
              child: HealthPicker(
                selected: _health,
                onSelected: (health) => setState(() => _health = health),
              ),
            ),
            FieldBox(
              label: 'Observation',
              required: true,
              error: _errors['observation'],
              helper: 'Include what you did, like watering or pruning.',
              child: JournalTextField(
                controller: _observation,
                hasError: _errors.containsKey('observation'),
                hint: 'What did you notice? New leaves, flowers, fruit, '
                    'pests, color changes...',
                multiline: true,
              ),
            ),
            PhotosField(
              links: _photos,
              error: _errors['photo_urls'],
              onAdd: (link) => setState(() => _photos.add(link)),
              onRemove: (i) => setState(() => _photos.removeAt(i)),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _actions(),
          ],
        ),
      ],
    );
  }

  /// Figma: Actions. Cancel and Save on the right.
  Widget _actions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        JournalButton(
          label: 'Cancel',
          style: JournalButtonStyle.ghost,
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 8),
        JournalButton(
          // Not in Figma: the label while the entry is being sent.
          label: _saving ? 'Saving...' : 'Save',
          onPressed: _saving ? null : _save,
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
            error: _errors['date'],
            child: PickerField(
              hasError: _errors.containsKey('date'),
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
            error: _errors['time'],
            child: PickerField(
              hasError: _errors.containsKey('time'),
              icon: 'assets/icons/journal_time.svg',
              value: timeText(_apiTime),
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
      error: _errors['height_cm'],
      // Figma: the last height helps to fill in the new one.
      helper: last == null ? null : 'Last time: ${heightText(last.heightCm)}',
      child: JournalTextField(
        controller: _height,
        hint: '0',
        suffix: 'cm',
        hasError: _errors.containsKey('height_cm'),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        // Only digits, dots and commas.
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
      ),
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
