// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/gardens/gardens_navigation.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/entry_form_screen.dart';
import 'package:urfunfarming_mobile/journal/screens/over_app_route.dart';
import 'package:urfunfarming_mobile/journal/widgets/add_button.dart';
import 'package:urfunfarming_mobile/journal/widgets/delete_sheet.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_empty_card.dart';
import 'package:urfunfarming_mobile/journal/widgets/journal_menu_sheet.dart';
import 'package:urfunfarming_mobile/journal/widgets/stage_header.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_viewer.dart';
import 'package:urfunfarming_mobile/journal/widgets/timeline_heading.dart';
import 'package:urfunfarming_mobile/journal/widgets/timeline_entry_skeleton.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Plant journal · Plant detail. One plant's timeline, newest
/// entry first.
///
/// With [readOnly] it is Figma's Viewer page, for buyers and visitors: the
/// plant, who grows it and the timeline, but no menus and no + button.
class PlantDetailScreen extends StatefulWidget {
  const PlantDetailScreen({
    super.key,
    required this.plant,
    this.readOnly = false,
    this.onGarden,
  });

  /// The plant from the list. Its latest stage colours the header right
  /// away, before the timeline has loaded.
  final JournalPlant plant;

  /// Only looking: nothing can be changed here.
  final bool readOnly;

  /// Set when this page was opened from a garden: goes back to that garden
  /// instead of opening it again.
  final VoidCallback? onGarden;

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  // Only the order on screen; the server always sends newest first.
  bool _oldestFirst = false;

  // True while the garden is opening or open, so extra taps do nothing.
  bool _openingGarden = false;

  @override
  void initState() {
    super.initState();
    // After the first frame: loading notifies the list screen too, and
    // that may not happen while this screen is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() =>
      context.read<JournalProvider>().loadDetail(widget.plant.id);

  // Owner tools (menus, +, Add first entry) only for the owner, and never
  // in the viewer's page.
  bool _canEdit(PlantDetail? detail) =>
      !widget.readOnly && detail != null && detail.isOwner;

  // Someone else's private journal: the server sends the plant but no
  // entries.
  bool _isPrivate(PlantDetail? detail) =>
      detail != null && !detail.isOwner && !detail.plant.isPublic;

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    // Only use the provider's plant once it is this one.
    final detail =
        journal.detail?.plant.id == widget.plant.id ? journal.detail : null;
    final bars = MediaQuery.paddingOf(context).bottom;
    // Figma: Plant detail · couldn't load. Grey header with no menu, no
    // sort and no + button, only the error card and Try again.
    final failed = journal.detailStatus == LoadStatus.error;
    return Stack(
      children: [
        _timeline(journal, detail, bars, failed),
        // Figma: New entry (floating), 16 px above the grower tools. Only
        // the owner can add entries, so it waits until we know who that is.
        if (!failed && detail != null && _canEdit(detail))
          Positioned(
            right: 20,
            bottom: bars + 16,
            child: AddButton(
              label: 'New entry',
              onPressed: () => _newEntry(detail),
            ),
          ),
      ],
    );
  }

  Widget _timeline(
    JournalProvider journal,
    PlantDetail? detail,
    double bars,
    bool failed,
  ) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // Room for the bars and the + button, like the list.
        padding: EdgeInsets.fromLTRB(20, 8, 20, bars + 16 + 58 + 16),
        children: [
          StageHeader(
            // The newest entry sets the colour. While loading, the list's
            // latest entry already tells us. No entries: the grey header.
            stage: failed
                ? null
                : detail != null
                    ? detail.latest?.stage
                    : widget.plant.latestEntry?.stage,
            name: detail?.plant.name ?? widget.plant.name,
            gardenName: detail?.plant.gardenName ?? widget.plant.gardenName,
            loading: !failed && detail == null,
            byline: widget.readOnly && detail != null
                ? 'Grown by ${detail.growerName} · Started '
                    '${longDate(detail.plant.plantingDate)}'
                : null,
            onBack: () => Navigator.of(context).maybePop(),
            onGarden: () => _openGarden(detail),
            // While loading it shows faded; after that only for the owner.
            onMenu: !widget.readOnly &&
                    !failed &&
                    (detail == null || detail.isOwner)
                ? () => _openMenu(detail!)
                : null,
          ),
          const SizedBox(height: 16),
          // Figma: a private journal shows only the notice, no Timeline.
          if (!_isPrivate(detail)) ...[
            TimelineHeading(
              oldestFirst: _oldestFirst,
              // Hidden once we know there is nothing to sort.
              onToggle: failed || (detail != null && detail.entries.isEmpty)
                  ? null
                  : () => setState(() => _oldestFirst = !_oldestFirst),
            ),
            const SizedBox(height: 16),
          ],
          ..._body(journal, detail),
        ],
      ),
    );
  }

  // Opens the plant's garden over the whole app, or goes back to it when
  // this page was opened from there.
  Future<void> _openGarden(PlantDetail? detail) async {
    final goBack = widget.onGarden;
    if (goBack != null) return goBack();
    if (_openingGarden) return;

    final gate = context.getInheritedWidgetOfExactType<LoginGate>();
    final gardenId = detail?.plant.gardenId ?? widget.plant.gardenId;
    if (gate == null || gardenId == null) {
      _say("Couldn't open the garden.");
      return;
    }

    final journal = context.read<JournalProvider>();
    final root = Navigator.of(context, rootNavigator: true);
    final api = GardensApi(gate.api);
    _openingGarden = true;
    try {
      final garden = await api.garden(gardenId);
      // The user may have left this page while the garden was loading.
      if (!mounted || !root.mounted) return;
      if (ModalRoute.of(context)?.isCurrent == false) return;
      await GardensNavigation(
        api: api,
        canCreate: gate.api.session?.grower ?? false,
        market: gate.api,
        onSessionCheck: gate.onSessionChange,
      ).openGarden(
        root.context,
        garden,
        ownerView: true,
        backLabel: 'Back to plant',
      );
      if (!mounted) return;
      // The plant may have been changed in the garden, so load it and the
      // list again.
      _load();
      journal.loadList();
    } on MarketFailure catch (e) {
      _say(e.message);
      // The session may have ended, so the app checks it again.
      gate.onSessionChange();
    } finally {
      _openingGarden = false;
    }
  }

  Future<void> _openMenu(PlantDetail detail) async {
    final plant = detail.plant;
    final choice = await showJournalMenu(
      context,
      name: plant.name,
      isPublic: plant.isPublic,
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case JournalMenuChoice.visibility:
        await _setVisibility(plant.id, !plant.isPublic);
      case JournalMenuChoice.delete:
        await _deleteJournal(plant);
    }
  }

  // After deleting, the journal is gone, so back to the list, where the
  // plant is no longer shown.
  Future<void> _deleteJournal(JournalPlant plant) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final message = await showDeleteJournalSheet(context, plant);
    if (message == null) return;
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  void _newEntry(PlantDetail detail) {
    openOverApp<void>(context, EntryFormScreen(detail: detail));
  }

  Future<void> _openEntryMenu(JournalEntry entry) async {
    final choice = await showEntryMenu(context, entry);
    if (!mounted || choice == null) return;
    switch (choice) {
      case EntryMenuChoice.edit:
        final detail = context.read<JournalProvider>().detail;
        if (detail == null) return;
        openOverApp<void>(
          context,
          EntryFormScreen(detail: detail, entry: entry),
        );
      case EntryMenuChoice.delete:
        if (await showDeleteEntrySheet(context, entry)) {
          _say('Entry deleted.');
        }
    }
  }

  Future<void> _setVisibility(int plantId, bool isPublic) async {
    final journal = context.read<JournalProvider>();
    try {
      _say(await journal.setVisibility(plantId, isPublic));
    } on MarketFailure catch (e) {
      _say(e.message);
    }
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<Widget> _body(JournalProvider journal, PlantDetail? detail) {
    if (journal.detailStatus == LoadStatus.error) {
      return [
        JournalEmptyCard(
          plain: true,
          icon: 'assets/icons/journal_wifi_off.svg',
          iconSize: 30,
          iconWell: const Color(0xFFF6E2DC),
          iconColor: AppColors.danger,
          title: "Couldn't load this journal",
          message: journal.detailError,
          // A 403 (no access) stays the same, so no Try again for it.
          buttonLabel: journal.detailNoAccess ? null : 'Try again',
          onPressed: _load,
        ),
      ];
    }
    if (detail == null || journal.detailStatus == LoadStatus.loading) {
      return [
        for (var i = 0; i < 3; i++) ...[
          const TimelineEntrySkeleton(),
          const SizedBox(height: 12),
        ],
      ];
    }
    if (_isPrivate(detail)) {
      // Figma: Buyer · Plant detail · private journal.
      final grower = detail.growerName;
      return [
        JournalEmptyCard(
          icon: 'assets/icons/journal_private_lock.svg',
          iconSize: 30,
          iconColor: const Color(0xFF3F9F74),
          title: 'This journal is private',
          message: '$grower keeps the journal for ${detail.plant.name} '
              "private, so its entries can't be shown. You can still see the "
              "other plants in $grower's garden.",
          buttonLabel: "View $grower's garden",
          onPressed: () => _openGarden(detail),
        ),
      ];
    }
    if (detail.entries.isEmpty && !_canEdit(detail)) {
      // Figma: Buyer · Plant detail · no entries yet. Nothing to add here.
      return [
        JournalEmptyCard(
          title: 'No entries yet',
          message: "${detail.growerName} hasn't logged anything for "
              '${detail.plant.name} yet. Check back later to see how it '
              'grows.',
        ),
      ];
    }
    if (detail.entries.isEmpty) {
      // Figma: Plant detail · no entries yet. Also what is left after the
      // last entry is deleted.
      return [
        JournalEmptyCard(
          title: 'No entries yet',
          message: 'Log the first entry for ${detail.plant.name} to start '
              'its timeline.',
          buttonLabel: 'Add first entry',
          onPressed: () => _newEntry(detail),
        ),
      ];
    }
    // The server sends newest first, so the entry before each one in time
    // is the next one in the list. Worked out before any flipping, so
    // "Oldest first" shows the same height changes.
    final newest = detail.entries;
    final previous = {
      for (var i = 0; i < newest.length; i++)
        newest[i].id: i + 1 < newest.length ? newest[i + 1] : null,
    };
    final entries = _oldestFirst ? newest.reversed : newest;
    return [
      for (final entry in entries) ...[
        EntryCard(
          entry: entry,
          previous: previous[entry.id],
          // Only the owner gets the menu.
          onMenu: _canEdit(detail) ? () => _openEntryMenu(entry) : null,
          onPhoto: (i) => showPhotoViewer(
            context,
            plantName: detail.plant.name,
            entry: entry,
            start: i,
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}
