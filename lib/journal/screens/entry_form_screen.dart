// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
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
import 'package:urfunfarming_mobile/widgets/page_heading.dart';

/// Figma: Plant journal · New entry for <plant>, and Edit entry. The form
/// for a new entry on one plant's timeline, or for changing one.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({
    super.key,
    required this.detail,
    this.entry,
    this.pickPhotos = pickFromGallery,
  });

  /// The plant the entry is for, with its entries so far.
  final PlantDetail detail;

  /// The entry to change. Null for a new entry.
  final JournalEntry? entry;

  /// Opens the gallery. Tests give a fake one.
  final Future<List<PhotoUpload>> Function(int limit) pickPhotos;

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

  // Photos the entry already has, the ids of the ones taken off, the
  // links added in this form and the photos picked on the phone.
  final List<EntryPhoto> _kept = [];
  final List<int> _removed = [];
  final List<String> _photos = [];
  final List<PhotoUpload> _uploads = [];

  bool get _editing => widget.entry != null;

  // Entries stay in order. A new entry can't be before the plant's latest
  // entry. An edited one stays between its neighbours on the timeline
  // (newest first, so the one before it in time is the next in the list).
  late final JournalEntry? _earliest;
  late final JournalEntry? _latest;

  @override
  void initState() {
    super.initState();
    // Editing: start from the entry as it is now.
    final entry = widget.entry;
    final entries = widget.detail.entries;
    final i = entry == null ? -1 : entries.indexWhere((e) => e.id == entry.id);
    if (entry == null) {
      _earliest = widget.detail.latest;
      _latest = null;
    } else {
      _earliest = i >= 0 && i + 1 < entries.length ? entries[i + 1] : null;
      _latest = i > 0 ? entries[i - 1] : null;
    }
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
      earliest: _earliest,
      latest: _latest,
      editing: _editing,
      photoCount: _kept.length + _photos.length + _uploads.length,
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
          uploads: _uploads,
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
          uploads: _uploads,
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
    final first = _earliest?.date ?? DateTime(1900);
    final last = _latest?.date ?? jakartaDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Days outside the entry's limits are greyed out. On a limit day
      // the time is checked when saving. The entry's own date always
      // stays in range, so an old entry still opens.
      firstDate: _date.isBefore(first) ? _date : first,
      lastDate: _date.isAfter(last) ? _date : last,
      selectableDayPredicate: (day) =>
          DateUtils.isSameDay(day, _date) ||
          dayAllowed(day, earliest: _earliest, latest: _latest),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  String? get _lastHeight {
    final last = widget.detail.latest;
    if (last == null || _editing) return null;
    return 'Last time: ${heightText(last.heightCm)}';
  }

  @override
  Widget build(BuildContext context) {
    final plant = widget.detail.plant;
    final bars = MediaQuery.paddingOf(context).bottom;
    final banner = _banner;
    final entry = widget.entry;
    return ListView(
      controller: _scroll,
      // Scrolling hides the keyboard, so it never covers the fields.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 8, 20, bars + 40),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: BackLink(onTap: () => Navigator.of(context).maybePop()),
        ),
        const SizedBox(height: 14),
        PageHeading(
          title: entry == null ? 'New entry' : 'Edit entry',
          subtitle: entry == null
              ? 'Write down how your plant is doing.'
              : '${longDate(entry.date)} · ${timeText(entry.time)}',
        ),
        const SizedBox(height: PageHeading.gapBelow),
        StageHeader(
          // Same colour as the plant's page: its newest entry's stage.
          stage: widget.detail.latest?.stage,
          name: plant.name,
          gardenName: plant.gardenName,
        ),
        const SizedBox(height: 14),
        FormCard(
          children: [
            if (banner != null) FormErrorBanner(banner),
            const RequiredNote(),
            DateTimeRow(
              date: pickerDate(_date),
              time: timeText(_apiTime),
              dateError: _errors['date'],
              timeError: _errors['time'],
              onPickDate: _pickDate,
              onPickTime: _pickTime,
            ),
            HeightField(
              controller: _height,
              error: _errors['height_cm'],
              // Figma: the last height helps to fill in a new entry. The
              // edit form does not show it.
              helper: _lastHeight,
            ),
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
              uploads: _uploads,
              onPick: (photos) => setState(() => _uploads.addAll(photos)),
              onRemoveUpload: (index) =>
                  setState(() => _uploads.removeAt(index)),
              pickPhotos: widget.pickPhotos,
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
}
