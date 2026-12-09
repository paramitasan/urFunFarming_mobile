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
import 'package:urfunfarming_mobile/journal/widgets/delete_sheet.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/photos_field.dart';
import 'package:urfunfarming_mobile/journal/widgets/stage_header.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · New entry for <plant>, and Edit entry. The form
/// for a new entry on one plant's timeline, or for changing one.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, required this.detail, this.entry});

  /// The plant the entry is for, with its entries so far.
  final PlantDetail detail;

  /// The entry to change. Null for a new entry.
  final JournalEntry? entry;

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

  // Photos the entry already has, the ids of the ones taken off, and the
  // links added in this form.
  final List<EntryPhoto> _kept = [];
  final List<int> _removed = [];
  final List<String> _photos = [];

  bool get _editing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    // Editing: start from the entry as it is now.
    final entry = widget.entry;
    if (entry != null) {
      final [hour, minute, ...] = entry.time.split(':');
      _date = entry.date;
      _time = TimeOfDay(hour: int.parse(hour), minute: int.parse(minute));
      _height.text = cmNumber(entry.heightCm);
      _observation.text = entry.observation;
      _stage = entry.stage;
      _health = entry.health;
      _kept.addAll(entry.photos);
    }
  }

  void _removePhoto(int index) {
    setState(() {
      // The entry's own photos come first in the row.
      if (index < _kept.length) {
        _removed.add(_kept.removeAt(index).id);
      } else {
        _photos.removeAt(index - _kept.length);
      }
    });
  }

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
      photoCount: _kept.length + _photos.length,
    );
    if (errors.isNotEmpty) {
      final empty = errors.containsValue(heightRequired) ||
          errors.containsValue(observationRequired);
      return _showErrors(
        errors,
        empty
            ? 'Some required fields are empty. Fill them in to save '
                '${_editing ? 'your changes' : 'this entry'}.'
            : null,
      );
    }

    setState(() => _saving = true);
    final journal = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final entry = widget.entry;
    try {
      if (entry == null) {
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
      } else {
        await journal.updateEntry(
          entry,
          date: _date,
          time: _apiTime,
          heightCm: parseHeight(_height.text)!,
          stage: _stage,
          health: _health,
          observation: _observation.text,
          photoUrls: _photos,
          removePhotos: _removed,
        );
      }
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
            content: Text(entry == null ? 'Entry saved.' : 'Changes saved.')),
      );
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

  // Delete from the edit form: after the sheet, back to the plant's
  // page, where the entry is gone.
  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (await showDeleteEntrySheet(context, widget.entry!)) {
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Entry deleted.')));
    }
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
    final planted = widget.detail.plant.plantingDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // The same limits as the website: not before planting, not later
      // than today. An older entry from before the planting date (if that
      // date was changed later) must still open.
      firstDate: _date.isBefore(planted) ? _date : planted,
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
          caption: switch (widget.entry) {
            final entry? =>
              'Edit entry · ${longDate(entry.date)} · ${timeText(entry.time)}',
            null => 'New entry for',
          },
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
              links: [for (final photo in _kept) photo.src, ..._photos],
              error: _errors['photo_urls'],
              onAdd: (link) => setState(() => _photos.add(link)),
              onRemove: _removePhoto,
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _actions(),
          ],
        ),
      ],
    );
  }

  /// Figma: Actions. Cancel and Save on the right; when editing, Delete
  /// on the left.
  Widget _actions() {
    final cancel = JournalButton(
      label: 'Cancel',
      style: JournalButtonStyle.ghost,
      onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
    );
    final save = JournalButton(
      // Not in Figma: the label while the entry is being sent.
      label: _saving ? 'Saving…' : 'Save',
      onPressed: _saving ? null : _save,
    );
    if (!_editing) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [cancel, const SizedBox(width: 8), save],
      );
    }
    final delete = JournalButton(
      label: 'Delete',
      icon: 'assets/icons/journal_trash_white.svg',
      style: JournalButtonStyle.danger,
      onPressed: _saving ? null : _delete,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Delete on the left and Cancel next to Save, like Figma. With
        // large text the space between them shrinks first; if they still
        // do not fit, Cancel goes under Delete and Save stays right.
        Expanded(
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            overflowSpacing: 8,
            children: [delete, cancel],
          ),
        ),
        const SizedBox(width: 8),
        save,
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
      // Figma: the last height helps to fill in a new entry. The edit
      // form does not show it.
      helper: last == null || _editing
          ? null
          : 'Last time: ${heightText(last.heightCm)}',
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
