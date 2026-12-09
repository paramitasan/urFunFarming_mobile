import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/widgets/dropdown_menu.dart';
import 'package:urfunfarming_mobile/journal/widgets/filter_option.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';

/// Opens the Filters sheet over the whole app. Apply changes the list;
/// closing it any other way keeps the filters as they were.
Future<void> showFiltersSheet(BuildContext context) {
  final journal = context.read<JournalProvider>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    // Taller than the default half screen.
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.forest.withAlpha(115), // 45%
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    // The root navigator is above the journal's provider, so pass it on.
    builder: (_) => ChangeNotifierProvider.value(
      value: journal,
      child: const FiltersSheet(),
    ),
  );
}

/// Figma: Filters sheet. Plant, Growth stage, Plant health and Sort by,
/// then Apply. Clearing filters happens on the list, with the pills.
class FiltersSheet extends StatefulWidget {
  const FiltersSheet({super.key});

  @override
  State<FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<FiltersSheet> {
  // The choices while the sheet is open. They only reach the list on
  // Apply.
  int? _plant;
  late Set<Stage> _stages;
  late Set<Health> _healths;
  late JournalSort _sort;

  // Figma: this sheet's drag strip is a little greyer than the menus'.
  static const _grabber = Color(0xFFD6E6D8);

  @override
  void initState() {
    super.initState();
    final journal = context.read<JournalProvider>();
    _plant = journal.plantFilter;
    _stages = {...journal.stages};
    _healths = {...journal.healths};
    _sort = journal.sort;
    // Fresh plant names for the Plant menu.
    journal.loadMyPlants();
  }

  Future<void> _pickPlant(BuildContext box) async {
    final plants = context.read<JournalProvider>().myPlants ?? const [];
    // The value -1 stands for "All plants", since null means "closed".
    final picked = await showDropdownMenu<int>(
      anchor: box,
      selected: _plant ?? -1,
      choices: [
        const MenuChoice(-1, 'All plants'),
        for (final plant in plants)
          MenuChoice(plant.id, plant.name, hint: plant.gardenName),
      ],
    );
    if (picked != null) setState(() => _plant = picked == -1 ? null : picked);
  }

  Future<void> _pickSort(BuildContext box) async {
    final picked = await showDropdownMenu<JournalSort>(
      anchor: box,
      selected: _sort,
      choices: [
        for (final sort in JournalSort.values) MenuChoice(sort, sort.label),
      ],
    );
    if (picked != null) setState(() => _sort = picked);
  }

  // The chosen plant's name. Before the plant list has loaded, the name
  // from the journal list is used if that plant is on this page.
  String _plantLabel(JournalProvider journal) {
    final id = _plant;
    if (id == null) return 'All plants';
    for (final plant in [...?journal.myPlants, ...journal.plants]) {
      if (plant.id == id) return plant.name;
    }
    // The name saved the last time this plant was applied.
    if (id == journal.plantFilter && journal.plantFilterName.isNotEmpty) {
      return journal.plantFilterName;
    }
    return 'One plant';
  }

  void _apply() {
    final journal = context.read<JournalProvider>();
    journal.applyFilters(
      plant: _plant,
      plantName: _plantLabel(journal),
      stages: _stages,
      healths: _healths,
      sort: _sort,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    // Figma leaves 34 below the buttons; more if the phone needs it.
    final bottom = math.max(34.0, MediaQuery.viewPaddingOf(context).bottom);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 10, 20, bottom),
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
                color: _grabber,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _header(),
          const SizedBox(height: 16),
          // On a short phone the choices scroll; the title stays.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Section(
                    label: 'Plant',
                    gap: 6,
                    child: Builder(
                      builder: (box) => _Dropdown(
                        value: _plantLabel(journal),
                        onTap: () => _pickPlant(box),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Section(
                    label: 'Growth stage',
                    gap: 4,
                    child: Column(
                      children: [
                        for (final stage in Stage.values)
                          FilterOption(
                            label: stage.label,
                            dot: stage.colors.solid,
                            count: journal.stageCounts[stage] ?? 0,
                            checked: _stages.contains(stage),
                            divider: stage != Stage.values.last,
                            onChanged: (on) => setState(() {
                              _stages = on
                                  ? {..._stages, stage}
                                  : (_stages.toSet()..remove(stage));
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Section(
                    label: 'Plant health',
                    gap: 4,
                    child: Column(
                      children: [
                        for (final health in Health.values)
                          FilterOption(
                            label: health.label,
                            dot: health.colors.solid,
                            count: journal.healthCounts[health] ?? 0,
                            checked: _healths.contains(health),
                            divider: health != Health.values.last,
                            onChanged: (on) => setState(() {
                              _healths = on
                                  ? {..._healths, health}
                                  : (_healths.toSet()..remove(health));
                            }),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Section(
                    label: 'Sort by',
                    gap: 6,
                    child: Builder(
                      builder: (box) => _Dropdown(
                        value: _sort.label,
                        onTap: () => _pickSort(box),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14 + 6),
                  AppButton(label: 'Apply', expand: true, onPressed: _apply),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // "Filters" and the round close button.
  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: const Text(
              'Filters',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                height: 1.5,
                color: AppColors.forest,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.border,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: () => Navigator.of(context).pop(),
            customBorder: const CircleBorder(),
            child: Semantics(
              button: true,
              label: 'Close',
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/journal_x.svg',
                    width: 18,
                    height: 18,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small bold label over its choices.
class _Section extends StatelessWidget {
  const _Section({required this.label, required this.gap, required this.child});

  final String label;
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.5,
            color: AppColors.forest,
          ),
        ),
        SizedBox(height: gap),
        child,
      ],
    );
  }
}

/// Figma: Dropdown (filter). The chosen value and a down arrow in a
/// 42 px box.
class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.value, required this.onTap});

  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: AppColors.field),
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 42,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SvgPicture.asset(
                  'assets/icons/journal_dropdown.svg',
                  width: 18,
                  height: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
