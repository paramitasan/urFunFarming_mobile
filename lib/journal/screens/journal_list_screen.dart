// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/screens/new_journal_screen.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/journal/widgets/add_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/active_filters.dart';
import 'package:urfunfarming_mobile/journal/widgets/filters_sheet.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_card_skeleton.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_empty_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_icon_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_pagination.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_search_field.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · List. The grower's journals, one card per plant.
class JournalListScreen extends StatefulWidget {
  const JournalListScreen({super.key});

  @override
  State<JournalListScreen> createState() => _JournalListScreenState();
}

class _JournalListScreenState extends State<JournalListScreen> {
  // Starts with the provider's search, so it shows again after coming back.
  late final _search =
      TextEditingController(text: context.read<JournalProvider>().query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    context.read<JournalProvider>().clearSearch();
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild whenever the provider calls notifyListeners().
    final journal = context.watch<JournalProvider>();
    final name = journal.api.market.session?.name ?? '';
    // Figma: with no journals at all, or when they could not load, there
    // is nothing to search or manage. An empty list because of a search
    // or a filter still needs the search bar and the pills.
    final nothingToShow = journal.listStatus == LoadStatus.error ||
        (journal.listStatus == LoadStatus.success &&
            journal.plants.isEmpty &&
            journal.query.isEmpty &&
            !journal.hasFilters);
    // How much of the bottom the floating bars cover.
    final bars = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        _list(journal, name, nothingToShow, bars),
        // Figma: the + sits 16 px above the grower tools, 20 px from the right.
        Positioned(
          right: 20,
          bottom: bars + 16,
          child: AddButton(label: 'New journal', onPressed: _newJournal),
        ),
      ],
    );
  }

  /// Opens the 3-step new journal inside the journal's own navigator.
  void _newJournal() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NewJournalScreen()),
    );
  }

  Widget _list(
    JournalProvider journal,
    String name,
    bool nothingToShow,
    double bars,
  ) {
    return RefreshIndicator(
      onRefresh: journal.refresh,
      child: ListView(
        // So the list can be pulled even when it is short or empty.
        physics: const AlwaysScrollableScrollPhysics(),
        // Room for the bars and the + button, so the last card can
        // scroll out from under them.
        padding: EdgeInsets.fromLTRB(20, 8, 20, bars + 16 + 58 + 16),
        children: [
          // Figma: Title row. Manage shows while loading too; without it
          // the row is 32 px high.
          SizedBox(
            height: nothingToShow ? 32 : 36,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Plant journal',
                    style: AppText.h1.copyWith(color: AppColors.forest),
                  ),
                ),
                if (!nothingToShow)
                  JournalIconButton(
                    icon: 'assets/icons/journal_edit.svg',
                    label: 'Manage',
                    // Managing mode comes in a later piece.
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Manage is coming soon.')),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hi $name, how are your plants today?',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          if (!nothingToShow) ...[
            JournalSearchField(
              controller: _search,
              onChanged: journal.search,
              onFilters: () => showFiltersSheet(context),
            ),
            const SizedBox(height: 14),
            if (journal.hasFilters) ...[
              const ActiveFilters(),
              const SizedBox(height: 14),
            ],
          ],
          ..._body(journal),
        ],
      ),
    );
  }

  List<Widget> _body(JournalProvider journal) {
    switch (journal.listStatus) {
      case LoadStatus.loading:
        return [
          for (var i = 0; i < 6; i++) ...[
            const JournalCardSkeleton(),
            const SizedBox(height: 10),
          ],
        ];
      case LoadStatus.error:
        return [
          // Figma: List · could not load. Try again goes back to the
          // loading skeleton.
          JournalEmptyCard(
            plain: true,
            icon: 'assets/icons/journal_wifi_off.svg',
            iconSize: 30,
            iconWell: const Color(0xFFF6E2DC),
            iconColor: AppColors.danger,
            title: "Couldn't load your journals",
            message: 'Check your internet connection, then try again.',
            buttonLabel: 'Try again',
            onPressed: journal.loadList,
          ),
        ];
      case LoadStatus.success:
        if (journal.plants.isEmpty && journal.query.isNotEmpty) {
          return [
            JournalEmptyCard(
              plain: true,
              icon: 'assets/icons/journal_no_results.svg',
              iconSize: 30,
              title: 'No journals match "${journal.query}"',
              message: 'Check the spelling, or search by plant name, garden '
                  'or something you wrote in a note.',
              buttonLabel: 'Clear search',
              onPressed: _clearSearch,
            ),
          ];
        }
        if (journal.plants.isEmpty && journal.hasFilters) {
          // Same card as an empty search, with the website's wording.
          return [
            JournalEmptyCard(
              plain: true,
              icon: 'assets/icons/journal_no_results.svg',
              iconSize: 30,
              title: 'No plants match these filters',
              message: 'Try another stage or health status, or clear the '
                  'filters.',
              buttonLabel: 'Clear all',
              onPressed: journal.clearFilters,
            ),
          ];
        }
        if (journal.plants.isEmpty) {
          return [
            JournalEmptyCard(
              title: 'Start your first journal',
              message: 'Pick one of your plants and write down how '
                  "it's doing. Your journals will show up here, one card "
                  'per plant.',
              buttonLabel: 'New journal',
              onPressed: _newJournal,
            ),
          ];
        }
        return [
          for (final plant in journal.plants) ...[
            JournalCard(
              plant: plant,
              // Opens inside the journal's own navigator, so the app's
              // bars stay on screen.
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlantDetailScreen(plant: plant),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (journal.numPages > 1) ...[
            // 10 under the last card + 4 = Figma's 14.
            const SizedBox(height: 4),
            JournalPagination(
              page: journal.page,
              numPages: journal.numPages,
              onPage: journal.goToPage,
            ),
          ],
        ];
    }
  }
}
