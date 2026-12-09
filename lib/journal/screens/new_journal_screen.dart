// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/choice_chips.dart';
import 'package:urfunfarming_mobile/journal/widgets/dropdown_menu.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/photos_field.dart';
import 'package:urfunfarming_mobile/journal/widgets/visibility_picker.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · New journal · step 1, 2 and 3. A journal always
/// starts with its first entry, so the form asks for the plant first,
/// then the entry. All answers stay here until the last step is saved.
class NewJournalScreen extends StatefulWidget {
  const NewJournalScreen({super.key, this.pickPhotos = pickFromGallery});

  /// Opens the gallery. Tests give a fake one.
  final Future<List<PhotoUpload>> Function(int limit) pickPhotos;

  @override
  State<NewJournalScreen> createState() => _NewJournalScreenState();
}

class _NewJournalScreenState extends State<NewJournalScreen> {
  // The step on screen, 1 to 3.
  int _step = 1;

  // Step 1: which plant, and who can see its journal.
  JournalPlant? _plant;
  bool _isPublic = false;

  // Step 2: the first entry's measurements. Starts at today and now, a
  // seedling and healthy, like the website.
  DateTime _date = jakartaDate();
  TimeOfDay _time = TimeOfDay.now();
  final _height = TextEditingController();
  Stage _stage = Stage.seedling;
  Health _health = Health.healthy;

  // Step 3: what the grower noticed, photo links and photos picked on
  // the phone.
  final _observation = TextEditingController();
  final List<String> _photos = [];
  final List<PhotoUpload> _uploads = [];

  // One message per field, keyed like the API, and the banner on top.
  Map<String, String> _errors = {};
  String? _banner;
  bool _saving = false;
  final _scroll = ScrollController();

  // Which step each field is on, keyed like the API, so an error from
  // the server opens the right step.
  static const _stepOf = {
    'planting': 1,
    'date': 2,
    'time': 2,
    'height_cm': 2,
    'stage': 2,
    'health': 2,
    'observation': 3,
    'photo_urls': 3,
  };

  @override
  void initState() {
    super.initState();
    // The grower's plants for the Plant menu.
    context.read<JournalProvider>().loadMyPlants();
  }

  @override
  void dispose() {
    _height.dispose();
    _observation.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _apiTime => apiTime(_time.hour, _time.minute);

  Future<void> _pickPlant(BuildContext box) async {
    final plants = context.read<JournalProvider>().myPlants ?? const [];
    final picked = await showDropdownMenu<int>(
      anchor: box,
      // -1 matches no plant, so nothing is ticked before the first pick.
      selected: _plant?.id ?? -1,
      choices: [
        for (final plant in plants)
          MenuChoice(plant.id, plant.name, hint: plant.gardenName),
      ],
    );
    if (picked == null) return;
    setState(() {
      _plant = plants.firstWhere((plant) => plant.id == picked);
      // A plant is chosen now, so its error can go.
      _errors = {};
      _banner = null;
    });
  }

  // The chosen plant's latest entry, when the journal list already has
  // it, so the new entry can't go before it. My plants doesn't send it,
  // so for a plant not on the list the server does the check.
  JournalEntry? get _latestEntry {
    final id = _plant?.id;
    final plants = context.read<JournalProvider>().plants;
    return plants.where((plant) => plant.id == id).firstOrNull?.latestEntry;
  }

  Future<void> _pickDate() async {
    final earliest = _latestEntry;
    final first = earliest?.date ?? DateTime(1900);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      // Not later than today, and the days before the latest entry are
      // greyed out. On its day the time is checked with Next.
      firstDate: _date.isBefore(first) ? _date : first,
      lastDate: jakartaDate(),
      selectableDayPredicate: (day) =>
          DateUtils.isSameDay(day, _date) ||
          dayAllowed(day, earliest: earliest),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  // The entry form's rules, keeping only the errors of one step.
  Map<String, String> _errorsOfStep(int step) {
    final all = validateEntry(
      date: _date,
      time: _apiTime,
      height: _height.text,
      observation: _observation.text,
      earliest: _latestEntry,
      photoCount: _photos.length + _uploads.length,
    );
    return {
      for (final MapEntry(:key, :value) in all.entries)
        if (_stepOf[key] == step) key: value,
    };
  }

  void _next() {
    if (_step == 1 && _plant == null) {
      return _showErrors(
        {'planting': 'Please choose a plant.'},
        'Choose a plant to continue.',
      );
    }
    if (_step == 2) {
      final errors = _errorsOfStep(2);
      if (errors.isNotEmpty) {
        return _showErrors(
          errors,
          errors.containsValue(heightRequired)
              ? 'Some required fields are empty. Fill them in to continue.'
              : null,
        );
      }
    }
    _goTo(_step + 1);
  }

  /// Saves the journal: first the entry, then the visibility. Nothing is
  /// sent before this, so Cancel on any step leaves no half journal.
  Future<void> _save() async {
    final errors = _errorsOfStep(3);
    if (errors.isNotEmpty) {
      return _showErrors(
        errors,
        errors.containsValue(observationRequired)
            ? 'Some required fields are empty. Fill them in to save this '
                'entry.'
            : null,
      );
    }

    setState(() => _saving = true);
    final journal = context.read<JournalProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final plant = _plant!;
    try {
      await journal.createEntry(
        plantId: plant.id,
        date: _date,
        time: _apiTime,
        heightCm: parseHeight(_height.text)!,
        stage: _stage,
        health: _health,
        observation: _observation.text,
        photoUrls: _photos,
        uploads: _uploads,
      );
    } on FormFailure catch (e) {
      // The entry was not saved, so the visibility is not sent either.
      _showServerErrors(e);
      if (mounted) setState(() => _saving = false);
      return;
    } on MarketFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      if (mounted) setState(() => _saving = false);
      return;
    }

    // The entry is saved now. Saving again would make a second entry, so
    // the form closes whatever the visibility call does.
    var message = 'Journal saved.';
    try {
      await journal.setVisibility(plant.id, _isPublic);
    } on MarketFailure {
      message = "Entry saved, but visibility didn't update. You can change "
          'it on the plant page.';
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => PlantDetailScreen(plant: plant)),
    );
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // The server's messages go under their fields, on the first step that
  // has one. Anything not about one field goes in the banner.
  void _showServerErrors(FormFailure e) {
    if (!mounted) return;
    final fields = {
      for (final key in e.fields.keys)
        if (_stepOf.containsKey(key)) key: e[key]!,
    };
    final other = [
      for (final MapEntry(:key, :value) in e.fields.entries)
        if (!_stepOf.containsKey(key)) ...value,
    ];
    final steps = [for (final key in fields.keys) _stepOf[key]!];
    setState(() {
      if (steps.isNotEmpty) _step = steps.reduce((a, b) => a < b ? a : b);
    });
    _showErrors(
      fields,
      // With no field to point at, the banner still says what went wrong.
      other.isNotEmpty ? other.join(' ') : (fields.isEmpty ? e.message : null),
    );
  }

  void _goTo(int step) {
    setState(() {
      _step = step;
      _errors = {};
      _banner = null;
    });
    // Each step starts at the top.
    _scroll.jumpTo(0);
  }

  void _showErrors(Map<String, String> errors, String? banner) {
    setState(() {
      _errors = errors;
      _banner = banner;
    });
    // Back to the top, where the banner is.
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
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
          child: BackLink(
            label: 'Back to journal',
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        const SizedBox(height: 14),
        _StepProgress(step: _step),
        const SizedBox(height: 14),
        switch (_step) {
          1 => const _Heading(
              title: 'Which plant?',
              subtitle: 'Start a journal for one of your plants.',
            ),
          2 => const _Heading(
              title: 'How is it doing?',
              subtitle: 'Measure it and pick its stage.',
            ),
          _ => const _Heading(
              title: 'What did you notice?',
              subtitle: 'Write it down and add photos if you like.',
            ),
        },
        const SizedBox(height: 14),
        FormCard(
          children: [
            if (banner != null) FormErrorBanner(banner),
            const RequiredNote(),
            ...switch (_step) {
              1 => _stepOne(),
              2 => _stepTwo(),
              _ => _stepThree(),
            },
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            _actions(),
          ],
        ),
      ],
    );
  }

  List<Widget> _stepOne() {
    return [
      FieldBox(
        label: 'Plant',
        required: true,
        error: _errors['planting'],
        helper: "Don't see your plant? Add it in My gardens",
        child: FormDropdown(
          value: _plant?.name ?? 'Choose a plant',
          semanticLabel: 'Plant',
          hasError: _errors.containsKey('planting'),
          onTap: _pickPlant,
        ),
      ),
      FieldBox(
        label: 'Visibility',
        helper: _isPublic ? 'Anyone can see it.' : 'Only you can see it.',
        child: VisibilityPicker(
          isPublic: _isPublic,
          onChanged: (value) => setState(() => _isPublic = value),
        ),
      ),
    ];
  }

  List<Widget> _stepTwo() {
    return [
      DateTimeRow(
        date: pickerDate(_date),
        time: timeText(_apiTime),
        dateError: _errors['date'],
        timeError: _errors['time'],
        onPickDate: _pickDate,
        onPickTime: _pickTime,
      ),
      HeightField(controller: _height, error: _errors['height_cm']),
      FieldBox(
        label: 'Growth stage',
        child: StagePicker(
          selected: _stage,
          onSelected: (stage) => setState(() => _stage = stage),
        ),
      ),
      FieldBox(
        label: 'Plant health',
        child: HealthPicker(
          selected: _health,
          onSelected: (health) => setState(() => _health = health),
        ),
      ),
    ];
  }

  List<Widget> _stepThree() {
    return [
      FieldBox(
        label: 'Observation',
        required: true,
        error: _errors['observation'],
        helper: 'Include what you did, like watering or pruning.',
        child: JournalTextField(
          controller: _observation,
          hasError: _errors.containsKey('observation'),
          hint: 'What did you notice? New leaves, flowers, fruit, pests, '
              'color changes...',
          multiline: true,
        ),
      ),
      PhotosField(
        links: _photos,
        error: _errors['photo_urls'],
        onAdd: (link) => setState(() => _photos.add(link)),
        onRemove: (index) => setState(() => _photos.removeAt(index)),
        uploads: _uploads,
        onPick: (photos) => setState(() => _uploads.addAll(photos)),
        onRemoveUpload: (index) => setState(() => _uploads.removeAt(index)),
        pickPhotos: widget.pickPhotos,
      ),
    ];
  }

  /// Figma: Actions. Cancel on the left; Back (after step 1) and Next on
  /// the right, or Save on the last step.
  Widget _actions() {
    final cancel = JournalButton(
      label: 'Cancel',
      style: JournalButtonStyle.ghost,
      onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
    );
    final forward = _step < 3
        ? JournalButton(label: 'Next', onPressed: _next)
        : JournalButton(
            // Not in Figma: the label while the journal is being sent.
            label: _saving ? 'Saving…' : 'Save',
            onPressed: _saving ? null : _save,
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Cancel on the left and Back next to Next, like Figma. With large
        // text, if they don't fit, Back goes under Cancel and the last
        // button stays right, like the entry form.
        Expanded(
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            overflowSpacing: 8,
            children: [
              cancel,
              if (_step > 1)
                JournalButton(
                  label: 'Back',
                  style: JournalButtonStyle.ghost,
                  onPressed: _saving ? null : () => _goTo(_step - 1),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        forward,
      ],
    );
  }
}

/// Figma: Progress. Three bars, green up to this step, then "Step n of 3".
class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of 3',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 3; i++) ...[
                if (i > 1) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= step ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Step $step of 3',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Figma: Heading. The step's question and a short line under it.
class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }
}
