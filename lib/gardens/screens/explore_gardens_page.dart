// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/garden_results.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/garden_card.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_list_controls.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/empty_state.dart';

/// Browses public gardens with or without an app session.
class ExploreGardensPage extends StatelessWidget {
  const ExploreGardensPage(
      {super.key, this.api, this.onOpenGarden, this.onSessionCheck});

  final GardensApi? api;
  final VoidCallback? onSessionCheck;
  final ValueChanged<Garden>? onOpenGarden;

  @override
  Widget build(BuildContext context) {
    final gate = context.dependOnInheritedWidgetOfExactType<LoginGate>();
    final market = gate?.api;
    final injectedApi = api;
    if (injectedApi == null && market == null) {
      return const EmptyState(
        title: 'Explore gardens',
        message: 'The gardens connection is unavailable.',
      );
    }

    return _ExploreGardensList(
      key: ObjectKey(injectedApi ?? market?.session ?? market),
      api: injectedApi ?? GardensApi(market!),
      onSessionCheck: onSessionCheck ??
          (injectedApi == null ? gate?.onSessionChange : null),
      onOpenGarden: onOpenGarden,
    );
  }
}

class _ExploreGardensList extends StatefulWidget {
  const _ExploreGardensList({
    super.key,
    required this.api,
    this.onSessionCheck,
    this.onOpenGarden,
  });

  final GardensApi api;
  final VoidCallback? onSessionCheck;
  final ValueChanged<Garden>? onOpenGarden;

  @override
  State<_ExploreGardensList> createState() => _ExploreGardensListState();
}

class _ExploreGardensListState extends State<_ExploreGardensList> {
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<GardenResults> _results;
  String _location = '';
  String _method = '';
  String _sort = 'newest';
  bool _showFilters = false;

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _location.isNotEmpty ||
      _method.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _results = _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<GardenResults> _load() async {
    final query = _search.text.trim();
    try {
      return await widget.api.explore(filters: {
        if (query.isNotEmpty) 'q': query,
        if (_location.isNotEmpty) 'location': _location,
        if (_method.isNotEmpty) 'method': _method,
        'sort': _sort,
      });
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

  Future<void> _refresh() async {
    _reload();
    // The FutureBuilder shows an error message when refreshing fails.
    await _results.then<void>((_) {}, onError: (Object _) {});
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _reload);
  }

  void _reset() {
    _search.clear();
    _location = '';
    _method = '';
    _sort = 'newest';
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 640;
            final inset = wide ? 40.0 : 20.0;
            return FutureBuilder<GardenResults>(
              future: _results,
              builder: (context, snapshot) {
                final data = snapshot.data;
                final locations = {
                  ...?data?.locations,
                  if (_location.isNotEmpty) _location
                };
                final methods = {
                  ...?data?.methods,
                  if (_method.isNotEmpty) _method
                };
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      wide ? 28 : 20,
                      inset,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      _ExploreHeading(wide: wide),
                      const SizedBox(height: 28),
                      GardensSearchField(
                        controller: _search,
                        label: 'Search gardens',
                        onChanged: _searchChanged,
                        onSubmitted: (_) => _reload(),
                      ),
                      const SizedBox(height: 12),
                      GardensSelect(
                        label: 'Location',
                        value: _location,
                        options: {
                          '': 'All locations',
                          for (final location in locations) location: location
                        },
                        onChanged: (value) {
                          _location = value;
                          _reload();
                        },
                      ),
                      const SizedBox(height: 20),
                      GardensFilterPanel(
                        expanded: _showFilters,
                        onToggle: () =>
                            setState(() => _showFilters = !_showFilters),
                        onReset: _reset,
                        child: GardensSelect(
                          label: 'Growing method',
                          value: _method,
                          options: {
                            '': 'All growing methods',
                            for (final method in methods) method: method
                          },
                          onChanged: (value) {
                            _method = value;
                            _reload();
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      GardensSortToolbar(
                        countLabel: _countLabel(data?.count),
                        sortLabel: 'Sort public gardens',
                        sort: _sort,
                        options: const {
                          'newest': 'Newest first',
                          'oldest': 'Oldest first',
                          'name': 'Name A–Z'
                        },
                        onChanged: (value) {
                          _sort = value;
                          _reload();
                        },
                      ),
                      const SizedBox(height: 20),
                      ..._resultsContent(snapshot),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _countLabel(int? count) {
    if (count == null) return 'Public gardens';
    return count == 1 ? '1 public garden' : '$count public gardens';
  }

  List<Widget> _resultsContent(AsyncSnapshot<GardenResults> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(
              child: CircularProgressIndicator(
                  semanticsLabel: 'Loading public gardens')),
        ),
      ];
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        GardensListMessage(
          title: 'Could not load public gardens',
          message:
              error is MarketFailure ? error.message : 'Try again in a moment.',
          action: AppButton(
              label: 'Retry',
              onPressed: _reload,
              style: AppButtonStyle.outline),
        ),
      ];
    }
    final gardens = snapshot.requireData.results;
    if (gardens.isEmpty) {
      return [
        GardensListMessage(
          title: _hasFilters ? 'No matching gardens' : 'No public gardens yet',
          message: _hasFilters
              ? 'Try a different search or clear the filters.'
              : 'Gardens shared by other growers will appear here.',
          action: _hasFilters
              ? AppButton(
                  label: 'Clear filters',
                  onPressed: _reset,
                  style: AppButtonStyle.outline)
              : null,
        ),
      ];
    }
    return [
      for (final garden in gardens)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GardenCard(
            key: ValueKey(garden.id),
            garden: garden,
            onOpen: () => widget.onOpenGarden?.call(garden),
          ),
        ),
    ];
  }
}

class _ExploreHeading extends StatelessWidget {
  const _ExploreHeading({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MEET THE GARDENS BEHIND THE FOOD',
          style: AppText.labelSmall
              .copyWith(color: AppColors.muted, letterSpacing: 1.6),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text('Explore gardens',
              style: AppText.h1.copyWith(fontSize: wide ? 44 : 32)),
        ),
        const SizedBox(height: 10),
        Text(
          'Public gardens from growers around the city. '
          'Your own gardens are not listed here.',
          style: AppText.body.copyWith(
              fontSize: wide ? 18 : 16, color: AppColors.muted, height: 1.45),
        ),
      ],
    );
  }
}
