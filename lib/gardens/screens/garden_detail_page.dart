// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/garden_results.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_list_controls.dart';
import 'package:urfunfarming_mobile/gardens/widgets/planting_card.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_search_field.dart';
import 'package:urfunfarming_mobile/widgets/page_heading.dart';

class GardenDetailPage extends StatefulWidget {
  const GardenDetailPage({
    super.key,
    required this.api,
    required this.gardenId,
    this.ownerView = false,
    this.backLabel,
    this.canAddPlanting = false,
    this.onSessionCheck,
    this.onAddPlanting,
    this.onOpenPlanting,
    this.onEditPlanting,
    this.onDeletePlanting,
    this.onOpenGrowerListings,
  });

  final GardensApi api;
  final int gardenId;
  final bool ownerView;

  /// The back link's text, when the page wasn't opened from a garden list.
  final String? backLabel;
  final bool canAddPlanting;
  final VoidCallback? onSessionCheck;
  final Future<bool> Function(Garden garden)? onAddPlanting;
  final ValueChanged<Planting>? onOpenPlanting;
  final Future<bool> Function(Planting planting)? onEditPlanting;
  final Future<bool> Function(Planting planting)? onDeletePlanting;
  final ValueChanged<GardenOwner>? onOpenGrowerListings;

  @override
  State<GardenDetailPage> createState() => _GardenDetailPageState();
}

class _GardenDetailPageState extends State<GardenDetailPage> {
  static const _months = {
    '': 'Any month',
    '1': 'January',
    '2': 'February',
    '3': 'March',
    '4': 'April',
    '5': 'May',
    '6': 'June',
    '7': 'July',
    '8': 'August',
    '9': 'September',
    '10': 'October',
    '11': 'November',
    '12': 'December',
  };

  final _search = TextEditingController();
  Timer? _debounce;
  late Future<GardenDetail> _results;
  String _month = '';
  String _method = '';
  String _sort = 'newest';
  bool _showFilters = false;

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty || _month.isNotEmpty || _method.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _results = _load();
  }

  @override
  void didUpdateWidget(covariant GardenDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gardenId != widget.gardenId ||
        oldWidget.ownerView != widget.ownerView ||
        oldWidget.api != widget.api) {
      _debounce?.cancel();
      _results = _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<GardenDetail> _load() async {
    final query = _search.text.trim();
    final filters = {
      if (query.isNotEmpty) 'q': query,
      if (_month.isNotEmpty) 'month': _month,
      if (_method.isNotEmpty) 'method': _method,
      'sort': _sort,
    };
    final api = widget.api;
    final gardenId = widget.gardenId;
    try {
      if (!widget.ownerView) {
        return await api.exploreGarden(gardenId, filters: filters);
      }

      final garden = await api.garden(gardenId);
      final plantings = await api.plantings(gardenId, filters: filters);
      return GardenDetail(garden: garden, plantings: plantings);
    } finally {
      if (mounted) widget.onSessionCheck?.call();
    }
  }

  void _reload() {
    _debounce?.cancel();
    final nextResults = _load();
    setState(() {
      _results = nextResults;
    });
  }

  void _reset() {
    _search.clear();
    _month = '';
    _method = '';
    _sort = 'newest';
    _reload();
  }

  Future<void> _refresh() async {
    _reload();
    await _results.then<void>((_) {}, onError: (Object _) {});
  }

  Future<void> _runAction(Future<bool> Function() action) async {
    if (await action() && mounted) _reload();
  }

  VoidCallback? _plantAction(
    Future<bool> Function(Planting planting)? action,
    Planting planting,
  ) {
    return action == null ? null : () => _runAction(() => action(planting));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 640;
                final inset = wide ? 40.0 : 20.0;
                return FutureBuilder<GardenDetail>(
                  key:
                      ValueKey((widget.api, widget.gardenId, widget.ownerView)),
                  future: _results,
                  builder: (context, snapshot) {
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(inset, 12, inset, 24),
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.forest,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 44),
                              ),
                              icon: const Icon(Icons.arrow_back, size: 18),
                              label: Text(widget.backLabel ??
                                  (widget.ownerView
                                      ? 'Back to My gardens'
                                      : 'Back to Explore gardens')),
                            ),
                          ),
                          ..._detailContent(snapshot, wide: wide),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _detailContent(AsyncSnapshot<GardenDetail> snapshot,
      {required bool wide}) {
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        GardensListMessage(
          title: 'Could not load garden',
          message:
              error is MarketFailure ? error.message : 'Try again in a moment.',
          action: AppButton(
              label: 'Retry',
              onPressed: _reload,
              style: AppButtonStyle.outline),
        ),
      ];
    }
    final data = snapshot.data;
    if (data == null) return [_loading()];

    final garden = data.garden;
    final privateNotes = garden.privateNotes;
    final ownerView = widget.ownerView || privateNotes != null;
    final add =
        ownerView && widget.canAddPlanting ? widget.onAddPlanting : null;
    final addButton = add == null
        ? null
        : AppButton(
            label: 'Add plant', onPressed: () => _runAction(() => add(garden)));
    final visibility = garden.isPublic ? 'Public garden' : 'Private garden';
    final gardenBy =
        ownerView ? visibility : '$visibility by ${garden.owner.displayName}';
    final summary =
        '${garden.location} · $gardenBy · ${_plantCount(garden.plantingCount)}';

    return [
      PageHeading(
        title: 'Plants in ${garden.name}',
        subtitle: summary,
        action: addButton,
      ),
      const SizedBox(height: PageHeading.gapBelow),
      _searchControls(ownerView, wide),
      if (ownerView) ...[
        const SizedBox(height: 16),
        _methodFilter(data.plantings.methods),
        if (privateNotes != null && privateNotes.isNotEmpty) ...[
          const SizedBox(height: 16),
          GardensListMessage(title: 'Private notes', message: privateNotes),
        ],
      ] else ...[
        const SizedBox(height: 20),
        _GrowerCard(
          garden: garden,
          onOpenListings: widget.onOpenGrowerListings,
        ),
      ],
      const SizedBox(height: 20),
      GardensSortToolbar(
        countLabel: _plantCount(data.plantings.count),
        subtitle: ownerView
            ? (garden.isPublic
                ? 'Plants in this public garden'
                : 'Only you can see these plants')
            : 'Public journals only',
        sortLabel: 'Sort plants',
        sort: _sort,
        options: const {
          'newest': 'Newest planted',
          'oldest': 'Oldest planted',
          'name': 'Name A–Z',
        },
        onChanged: (value) {
          _sort = value;
          _reload();
        },
      ),
      const SizedBox(height: 20),
      if (snapshot.connectionState == ConnectionState.waiting)
        _loading()
      else
        ..._plantingCards(data.plantings,
            ownerView: ownerView, addButton: addButton),
    ];
  }

  Widget _searchControls(bool ownerView, bool wide) {
    final search = AppSearchField(
      controller: _search,
      hint: 'Search plants in this garden',
      maxLength: 100,
      onChanged: (_) {
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 300), _reload);
      },
      onSubmitted: (_) => _reload(),
    );
    if (!ownerView) return search;

    final month = GardensSelect(
      label: 'Planting month',
      value: _month,
      options: _months,
      onChanged: (value) {
        _month = value;
        _reload();
      },
    );
    if (wide) {
      return Row(
        // Lines up with the box, not with the counter under it.
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: search),
          const SizedBox(width: 12),
          SizedBox(width: 200, child: month),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [search, const SizedBox(height: 12), month],
    );
  }

  Widget _methodFilter(List<String> methods) {
    final options = {...methods, if (_method.isNotEmpty) _method};
    return GardensFilterPanel(
      expanded: _showFilters,
      onToggle: () => setState(() => _showFilters = !_showFilters),
      onReset: _reset,
      child: GardensSelect(
        label: 'Growing method',
        value: _method,
        options: {
          '': 'All growing methods',
          for (final method in options) method: method
        },
        onChanged: (value) {
          _method = value;
          _reload();
        },
      ),
    );
  }

  List<Widget> _plantingCards(
    PlantingResults data, {
    required bool ownerView,
    required Widget? addButton,
  }) {
    if (data.results.isEmpty) {
      return [
        GardensListMessage(
          title:
              _hasFilters ? 'No plants match these filters' : 'No plants yet',
          message: _hasFilters
              ? 'Try a different search or clear the filters.'
              : (ownerView
                  ? 'Plants added to this garden will appear here.'
                  : 'This grower hasn’t added any plants yet.'),
          action: _hasFilters
              ? AppButton(
                  label: 'Clear filters',
                  onPressed: _reset,
                  style: AppButtonStyle.outline)
              : addButton,
        ),
      ];
    }

    return [
      for (final planting in data.results)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PlantingCard(
            key: ValueKey(planting.id),
            planting: planting,
            ownerView: ownerView,
            onOpenJournal: () => widget.onOpenPlanting?.call(planting),
            onEdit: ownerView
                ? _plantAction(widget.onEditPlanting, planting)
                : null,
            onDelete: ownerView
                ? _plantAction(widget.onDeletePlanting, planting)
                : null,
          ),
        ),
    ];
  }

  String _plantCount(int count) => count == 1 ? '1 plant' : '$count plants';

  Widget _loading() => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading plants')),
      );
}

class _GrowerCard extends StatelessWidget {
  const _GrowerCard({required this.garden, this.onOpenListings});

  final Garden garden;
  final ValueChanged<GardenOwner>? onOpenListings;

  @override
  Widget build(BuildContext context) {
    final owner = garden.owner;
    final avatar = owner.displayName.isEmpty
        ? '?'
        : owner.displayName.characters.first.toUpperCase();
    final place = owner.area.isEmpty ? 'Grower' : 'Grower · ${owner.area}';
    final openListings = onOpenListings;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppShadows.navbar,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    child: Text(avatar, style: AppText.label),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(owner.displayName, style: AppText.label),
                      Text(place,
                          style:
                              AppText.caption.copyWith(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            if (garden.publicSummary.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(garden.publicSummary,
                  style: AppText.small.copyWith(color: AppColors.muted)),
            ],
            if (openListings != null)
              TextButton(
                onPressed: () => openListings(owner),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.forest,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 44),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                        child: Text('See ${owner.displayName}’s listings',
                            style: AppText.label)),
                    const SizedBox(width: 6),
                    const Icon(Icons.arrow_forward, size: 17),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
