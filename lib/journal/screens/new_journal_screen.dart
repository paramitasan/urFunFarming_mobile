// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/choice_chips.dart';
import 'package:urfunfarming_mobile/journal/widgets/dropdown_menu.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/visibility_picker.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · New journal · step 1, 2 and 3. A journal always
/// starts with its first entry, so the form asks for the plant first,
/// then the entry. All answers stay here until the last step is saved.
class NewJournalScreen extends StatefulWidget {
  const NewJournalScreen({super.key});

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

  // One message per field, keyed like the API, and the banner on top.
  Map<String, String> _errors = {};
  String? _banner;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // The grower's plants for the Plant menu.
    context.read<JournalProvider>().loadMyPlants();
  }

  @override
  void dispose() {
    _height.dispose();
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

  Future<void> _pickDate() async {
    final planted = _plant!.plantingDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(planted) ? planted : _date,
      // Like the website: not before planting, not later than today.
      firstDate: planted,
      lastDate: jakartaDate(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  // Step 2's rules are the entry form's, for its own fields only.
  Map<String, String> _stepTwoErrors() {
    final all = validateEntry(
      date: _date,
      time: _apiTime,
      height: _height.text,
      // Step 3 is checked on its own.
      observation: '-',
      plantingDate: _plant!.plantingDate,
    );
    return {
      for (final key in const ['date', 'time', 'height_cm'])
        if (all[key] != null) key: all[key]!,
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
      final errors = _stepTwoErrors();
      if (errors.isNotEmpty) {
        return _showErrors(
          errors,
          errors.containsValue(heightRequired)
              ? 'Some required fields are empty. Fill them in to continue.'
              : null,
        );
      }
      // Step 3 comes in the next part.
      return;
    }
    _goTo(_step + 1);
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
          _ => const _Heading(
              title: 'How is it doing?',
              subtitle: 'Measure it and pick its stage.',
            ),
        },
        const SizedBox(height: 14),
        FormCard(
          children: [
            if (banner != null) FormErrorBanner(banner),
            const RequiredNote(),
            ...switch (_step) {
              1 => _stepOne(),
              _ => _stepTwo(),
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

  /// Figma: Actions. Cancel on the left; Back (after step 1) and Next on
  /// the right.
  Widget _actions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        JournalButton(
          label: 'Cancel',
          style: JournalButtonStyle.ghost,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_step > 1) ...[
              JournalButton(
                label: 'Back',
                style: JournalButtonStyle.ghost,
                onPressed: () => _goTo(_step - 1),
              ),
              const SizedBox(width: 8),
            ],
            JournalButton(label: 'Next', onPressed: _next),
          ],
        ),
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
