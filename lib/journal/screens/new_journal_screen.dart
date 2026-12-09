// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/dropdown_menu.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/visibility_picker.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · New journal · step 1 of 3. A journal always
/// starts with its first entry, so the form asks for the plant first,
/// then the entry. All answers stay here until the last step is saved.
class NewJournalScreen extends StatefulWidget {
  const NewJournalScreen({super.key});

  @override
  State<NewJournalScreen> createState() => _NewJournalScreenState();
}

class _NewJournalScreenState extends State<NewJournalScreen> {
  // Step 1: which plant, and who can see its journal.
  JournalPlant? _plant;
  bool _isPublic = false;

  // One message per field, keyed like the API, and the banner on top.
  Map<String, String> _errors = {};
  String? _banner;

  @override
  void initState() {
    super.initState();
    // The grower's plants for the Plant menu.
    context.read<JournalProvider>().loadMyPlants();
  }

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

  void _next() {
    if (_plant == null) {
      setState(() {
        _errors = {'planting': 'Please choose a plant.'};
        _banner = 'Choose a plant to continue.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bars = MediaQuery.paddingOf(context).bottom;
    final banner = _banner;
    return ListView(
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
        const _StepProgress(step: 1),
        const SizedBox(height: 14),
        const _Heading(
          title: 'Which plant?',
          subtitle: 'Start a journal for one of your plants.',
        ),
        const SizedBox(height: 14),
        FormCard(
          children: [
            if (banner != null) FormErrorBanner(banner),
            const RequiredNote(),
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
              helper: _isPublic
                  ? 'Other growers and buyers can see its journal.'
                  : 'Only you can see its journal.',
              child: VisibilityPicker(
                isPublic: _isPublic,
                onChanged: (value) => setState(() => _isPublic = value),
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                JournalButton(
                  label: 'Cancel',
                  style: JournalButtonStyle.ghost,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                JournalButton(label: 'Next', onPressed: _next),
              ],
            ),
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
