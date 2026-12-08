// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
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
    // Figma: with no journals at all there is nothing to search.
    final noJournals = journal.listStatus == LoadStatus.success &&
        journal.plants.isEmpty &&
        journal.query.isEmpty;
    return RefreshIndicator(
      onRefresh: journal.refresh,
      child: ListView(
        // So the list can be pulled even when it is short or empty.
        physics: const AlwaysScrollableScrollPhysics(),
        // The bars float over the bottom of the list.
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          // Figma: Title row, 36 px high so the title stays put when
          // the Manage button is hidden.
          SizedBox(
            height: 36,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Plant journal',
                    style: AppText.h1.copyWith(color: AppColors.forest),
                  ),
                ),
                // Only when there are journals to manage.
                if (journal.listStatus == LoadStatus.success &&
                    journal.plants.isNotEmpty)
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
          if (!noJournals) ...[
            JournalSearchField(
              controller: _search,
              onChanged: journal.search,
              // The filters sheet comes after the Django filters change.
              onFilters: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Filters are coming soon.')),
              ),
            ),
            const SizedBox(height: 14),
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
          JournalEmptyCard(
            title: 'Could not load your journals',
            message: journal.listError,
            buttonLabel: 'Retry',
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
        if (journal.plants.isEmpty) {
          return [
            JournalEmptyCard(
              title: 'Start your first journal',
              message: 'Pick one of your plants and write down how '
                  "it's doing. Your journals will show up here, one card "
                  'per plant.',
              buttonLabel: 'New journal',
              // The 3-step new journal comes in a later piece.
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('New journal is coming soon.')),
              ),
            ),
          ];
        }
        return [
          for (final plant in journal.plants) ...[
            JournalCard(
              plant: plant,
              // The timeline screen comes in the next piece.
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Timeline is coming soon.')),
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
