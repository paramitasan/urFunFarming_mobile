// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_card_skeleton.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_empty_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_search_field.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · List. The grower's journals, one card per plant.
class JournalListScreen extends StatelessWidget {
  const JournalListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: rebuild whenever the provider calls notifyListeners().
    final journal = context.watch<JournalProvider>();
    final name = journal.api.market.session?.name ?? '';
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
          Text(
            'Plant journal',
            style: AppText.h1.copyWith(color: AppColors.forest),
          ),
          const SizedBox(height: 4),
          Text(
            'Hi $name, how are your plants today?',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          JournalSearchField(
            initialText: journal.query,
            onChanged: journal.search,
            // The filters sheet comes after the Django filters change.
            onFilters: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Filters are coming soon.')),
            ),
          ),
          const SizedBox(height: 14),
          ..._body(context, journal),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, JournalProvider journal) {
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
        // Plain names for now; the real journal cards come next.
        return [
          for (final plant in journal.plants) ListTile(title: Text(plant.name)),
        ];
    }
  }
}
