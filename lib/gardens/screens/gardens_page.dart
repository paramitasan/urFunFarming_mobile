// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/garden_results.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/garden_card.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/empty_state.dart';

/// Lists gardens for the app's signed-in user.
class GardensPage extends StatelessWidget {
  const GardensPage({
    super.key,
    this.api,
    this.canCreate,
    this.onCreateGarden,
    this.onOpenGarden,
    this.onEditGarden,
    this.onDeleteGarden,
  });

  final GardensApi? api;
  final bool? canCreate;

  /// Return true after a change so the list reloads.
  final Future<bool> Function()? onCreateGarden;
  final Future<bool> Function(Garden garden)? onOpenGarden;
  final Future<bool> Function(Garden garden)? onEditGarden;
  final Future<bool> Function(Garden garden)? onDeleteGarden;

  @override
  Widget build(BuildContext context) {
    final gate = context.dependOnInheritedWidgetOfExactType<LoginGate>();
    final session = gate?.api.session;
    final injectedApi = api;
    if (injectedApi == null && session == null) {
      return const EmptyState(
        title: 'My gardens',
        message: 'Log in to see your gardens.',
      );
    }

    return _GardensList(
      key: ObjectKey(injectedApi ?? session),
      api: injectedApi ?? GardensApi(gate!.api),
      canCreate: canCreate ?? session?.grower ?? false,
      onSessionChange: injectedApi == null ? gate?.onSessionChange : null,
      onCreateGarden: onCreateGarden,
      onOpenGarden: onOpenGarden,
      onEditGarden: onEditGarden,
      onDeleteGarden: onDeleteGarden,
    );
  }
}

class _GardensList extends StatefulWidget {
  const _GardensList({
    super.key,
    required this.api,
    required this.canCreate,
    this.onSessionChange,
    this.onCreateGarden,
    this.onOpenGarden,
    this.onEditGarden,
    this.onDeleteGarden,
  });

  final GardensApi api;
  final bool canCreate;
  final VoidCallback? onSessionChange;
  final Future<bool> Function()? onCreateGarden;
  final Future<bool> Function(Garden garden)? onOpenGarden;
  final Future<bool> Function(Garden garden)? onEditGarden;
  final Future<bool> Function(Garden garden)? onDeleteGarden;

  @override
  State<_GardensList> createState() => _GardensListState();
}

class _GardensListState extends State<_GardensList> {
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<GardenResults> _results;
  String _location = '';
  String _visibility = '';
  String _sort = 'newest';
  bool _showFilters = false;

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _location.isNotEmpty ||
      _visibility.isNotEmpty;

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
      return await widget.api.myGardens(filters: {
        if (query.isNotEmpty) 'q': query,
        if (_location.isNotEmpty) 'location': _location,
        if (_visibility.isNotEmpty) 'visibility': _visibility,
        'sort': _sort,
      });
    } on MarketFailure catch (error) {
      if (mounted && error.status == 401) widget.onSessionChange?.call();
      rethrow;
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
    // FutureBuilder presents errors for both the initial load and refresh.
    await _results.then<void>((_) {}, onError: (Object _) {});
  }

  void _searchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _reload);
  }

  void _reset() {
    _search.clear();
    _location = '';
    _visibility = '';
    _sort = 'newest';
    _reload();
  }

  Future<void> _runAction(Future<bool> Function() action) async {
    if (await action() && mounted) _reload();
  }

  VoidCallback? _gardenAction(
    Future<bool> Function(Garden garden)? action,
    Garden garden,
  ) {
    return action == null ? null : () => _runAction(() => action(garden));
  }

  @override
  Widget build(BuildContext context) {
    final create = widget.canCreate ? widget.onCreateGarden : null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: FutureBuilder<GardenResults>(
          future: _results,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final locations = {
              if (_location.isNotEmpty) _location,
              ...?data?.locations
            };
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Semantics(
                          header: true,
                          child: const Text('My gardens', style: AppText.h1)),
                      if (create != null)
                        AppButton(
                            label: 'Add garden',
                            onPressed: () => _runAction(create)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Manage your gardens and the plants in them.',
                    style: AppText.body.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _search,
                    onChanged: _searchChanged,
                    onSubmitted: (_) => _reload(),
                    textInputAction: TextInputAction.search,
                    maxLength: 100,
                    decoration: InputDecoration(
                      labelText: 'Search my gardens',
                      counterText: '',
                      prefixIcon:
                          const Icon(Icons.search, color: AppColors.muted),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        borderSide: const BorderSide(color: AppColors.field),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _GardenSelect(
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
                  const SizedBox(height: 16),
                  _filterPanel(data?.visibilityCounts ?? const {}),
                  const SizedBox(height: 16),
                  _resultsToolbar(data?.count),
                  const SizedBox(height: 16),
                  ..._resultsContent(snapshot),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _filterPanel(Map<String, int> counts) {
    const options = {
      '': ('All', 'total'),
      'public': ('Public', 'public'),
      'private': ('Private', 'private')
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                const Text('Filters', style: AppText.h3),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: () =>
                          setState(() => _showFilters = !_showFilters),
                      child:
                          Text(_showFilters ? 'Hide filters' : 'Show filters'),
                    ),
                    TextButton(onPressed: _reset, child: const Text('Reset')),
                  ],
                ),
              ],
            ),
            if (_showFilters)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final entry in options.entries)
                      ChoiceChip(
                        label: Text(
                          counts.containsKey(entry.value.$2)
                              ? '${entry.value.$1} (${counts[entry.value.$2]})'
                              : entry.value.$1,
                        ),
                        selected: _visibility == entry.key,
                        onSelected: (_) {
                          _visibility = entry.key;
                          _reload();
                        },
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _resultsToolbar(int? count) {
    final countLabel = Text(
      count == null ? 'Gardens' : (count == 1 ? '1 garden' : '$count gardens'),
      style: AppText.h3,
    );
    final sort = _GardenSelect(
      label: 'Sort gardens',
      value: _sort,
      options: const {
        'newest': 'Newest first',
        'oldest': 'Oldest first',
        'name': 'Name A–Z'
      },
      onChanged: (value) {
        _sort = value;
        _reload();
      },
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 540) {
          return Row(
            children: [
              Expanded(child: countLabel),
              const SizedBox(width: 16),
              SizedBox(width: 200, child: sort)
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [countLabel, const SizedBox(height: 8), sort],
        );
      },
    );
  }

  List<Widget> _resultsContent(AsyncSnapshot<GardenResults> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(
              child:
                  CircularProgressIndicator(semanticsLabel: 'Loading gardens')),
        ),
      ];
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        _GardenListMessage(
          title: 'Could not load gardens',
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
        _GardenListMessage(
          title: _hasFilters ? 'No matching gardens' : 'No gardens yet',
          message: _hasFilters
              ? 'Try a different search or clear the filters.'
              : 'Gardens you create will appear here.',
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
            ownerView: true,
            onOpen: _gardenAction(widget.onOpenGarden, garden) ?? () {},
            onEdit: _gardenAction(widget.onEditGarden, garden),
            onDelete: _gardenAction(widget.onDeleteGarden, garden),
          ),
        ),
    ];
  }
}

class _GardenSelect extends StatelessWidget {
  const _GardenSelect({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: AppColors.field),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              borderRadius: BorderRadius.circular(AppRadii.md),
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppColors.forest),
              items: [
                for (final option in options.entries)
                  DropdownMenuItem(
                    value: option.key,
                    child: Text(option.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (selection) {
                if (selection != null && selection != value) {
                  onChanged(selection);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _GardenListMessage extends StatelessWidget {
  const _GardenListMessage(
      {required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(title, textAlign: TextAlign.center, style: AppText.h3),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: AppColors.muted)),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
