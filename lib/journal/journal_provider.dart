import 'dart:async';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// What a screen shows: a spinner, the data, or the error with Retry.
enum LoadStatus { loading, success, error }

/// The journal module's state, shared by every journal screen.
class JournalProvider extends ChangeNotifier {
  JournalProvider(this.api);

  final JournalApi api;

  // The list of journals.
  LoadStatus listStatus = LoadStatus.loading;
  String listError = '';
  List<JournalPlant> plants = const [];
  int page = 1;
  int numPages = 1;
  int count = 0;
  String query = '';

  // The Filters sheet: one plant or all (null), the ticked stages and
  // health values (none ticked means all), and the order.
  int? plantFilter;

  /// The chosen plant's name, for its pill on the list.
  String plantFilterName = '';
  Set<Stage> stages = const {};
  Set<Health> healths = const {};
  JournalSort sort = JournalSort.recent;

  /// The numbers next to each box in the Filters sheet.
  Map<Stage, int> stageCounts = const {};
  Map<Health, int> healthCounts = const {};

  Timer? _searchWait;
  // Counts list loads, so an older answer never replaces a newer one.
  int _listAsked = 0;

  /// Loads the current page with the current search.
  Future<void> loadList() async {
    final asked = ++_listAsked;
    listStatus = LoadStatus.loading;
    notifyListeners();
    try {
      final result = await api.list(
        query: query,
        plant: plantFilter,
        // In the enum's order, so the link is the same every time.
        stages: [
          for (final s in Stage.values)
            if (stages.contains(s)) s
        ],
        healths: [
          for (final h in Health.values)
            if (healths.contains(h)) h
        ],
        sort: sort.api,
        page: page,
      );
      if (asked != _listAsked) return;
      plants = result.plants;
      page = result.page;
      numPages = result.numPages;
      count = result.count;
      stageCounts = result.stageCounts;
      healthCounts = result.healthCounts;
      listStatus = LoadStatus.success;
    } on MarketFailure catch (e) {
      if (asked != _listAsked) return;
      listError = e.message;
      listStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Pull to refresh: same page, same search.
  Future<void> refresh() => loadList();

  Future<void> goToPage(int newPage) {
    page = newPage;
    return loadList();
  }

  /// Waits for a pause in typing, then searches from page 1.
  void search(String text) {
    _searchWait?.cancel();
    _searchWait = Timer(const Duration(milliseconds: 300), () {
      query = text.trim();
      page = 1;
      loadList();
    });
  }

  /// True when a plant, stage or health filter is on (the sort is not a
  /// filter). The list then shows a pill for each one.
  bool get hasFilters =>
      plantFilter != null || stages.isNotEmpty || healths.isNotEmpty;

  /// Apply in the Filters sheet: the new choices, from page 1.
  Future<void> applyFilters({
    required int? plant,
    String plantName = '',
    required Set<Stage> stages,
    required Set<Health> healths,
    required JournalSort sort,
  }) {
    plantFilter = plant;
    plantFilterName = plant == null ? '' : plantName;
    this.stages = stages;
    this.healths = healths;
    this.sort = sort;
    page = 1;
    return loadList();
  }

  // The × on a pill: the same filters without that one.
  Future<void> removePlantFilter() =>
      applyFilters(plant: null, stages: stages, healths: healths, sort: sort);

  Future<void> removeStage(Stage stage) => applyFilters(
        plant: plantFilter,
        plantName: plantFilterName,
        stages: stages.toSet()..remove(stage),
        healths: healths,
        sort: sort,
      );

  Future<void> removeHealth(Health health) => applyFilters(
        plant: plantFilter,
        plantName: plantFilterName,
        stages: stages,
        healths: healths.toSet()..remove(health),
        sort: sort,
      );

  /// "Clear all": no plant, stage or health filter. The sort stays.
  Future<void> clearFilters() =>
      applyFilters(plant: null, stages: {}, healths: {}, sort: sort);

  /// "Clear search": all journals again, right away.
  void clearSearch() {
    _searchWait?.cancel();
    query = '';
    page = 1;
    loadList();
  }

  /// All of the grower's plants, for the Plant menu in the Filters sheet.
  /// Null until loaded.
  List<JournalPlant>? myPlants;

  /// Loads [myPlants] each time the Filters sheet opens, so a plant added
  /// in My gardens shows up. The old list stays while it loads. If it
  /// fails, the menu shows what it had (or just "All plants").
  Future<void> loadMyPlants() async {
    try {
      myPlants = await api.myPlants();
      notifyListeners();
    } on MarketFailure {
      // Nothing to show; the list itself still works.
    }
  }

  // One plant's timeline.
  LoadStatus detailStatus = LoadStatus.loading;
  String detailError = '';
  PlantDetail? detail;

  /// The last load was a 403: no access to this plant (its garden is
  /// private). Trying again won't change that.
  bool detailNoAccess = false;

  // Same idea as _listAsked, for the timeline.
  int _detailAsked = 0;

  /// Loads one plant with all its entries, newest first.
  Future<void> loadDetail(int plantId) async {
    final asked = ++_detailAsked;
    detailStatus = LoadStatus.loading;
    // Opening another plant must not show the last one while loading.
    if (detail?.plant.id != plantId) detail = null;
    notifyListeners();
    try {
      final result = await api.plant(plantId);
      if (asked != _detailAsked) return;
      detail = result;
      detailStatus = LoadStatus.success;
    } on MarketFailure catch (e) {
      if (asked != _detailAsked) return;
      detailError = e.message;
      detailNoAccess = e.status == 403;
      detailStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Makes a journal public or private and returns the server's message,
  /// e.g. "Cherry Tomato is now public". Throws [MarketFailure] if it
  /// fails, so the screen can show why.
  Future<String> setVisibility(int plantId, bool isPublic) async {
    final message = await api.setVisibility(plantId, isPublic);
    await _reloadAfterChange(plantId);
    return message;
  }

  /// Saves a new entry ([uploads] are photos picked on the phone), then
  /// updates the timeline and the list. Throws
  /// [FormFailure] with a message per field when the server turns it down.
  Future<void> createEntry({
    required int plantId,
    required DateTime date,
    required String time,
    required double heightCm,
    required Stage stage,
    required Health health,
    required String observation,
    List<String> photoUrls = const [],
    List<PhotoUpload> uploads = const [],
  }) async {
    await api.createEntry(
      plantId: plantId,
      date: date,
      time: time,
      heightCm: heightCm,
      stage: stage,
      health: health,
      observation: observation,
      photoUrls: photoUrls,
      uploads: uploads,
    );
    await _reloadAfterChange(plantId);
  }

  /// Saves changes to an entry. [removePhotos] are the ids of photos to
  /// delete. Throws [FormFailure] when the server turns it down.
  Future<void> updateEntry(
    JournalEntry entry, {
    required DateTime date,
    required String time,
    required double heightCm,
    required Stage stage,
    required Health health,
    required String observation,
    List<String> photoUrls = const [],
    List<int> removePhotos = const [],
    List<PhotoUpload> uploads = const [],
  }) async {
    await api.updateEntry(
      entry.id,
      date: date,
      time: time,
      heightCm: heightCm,
      stage: stage,
      health: health,
      observation: observation,
      photoUrls: photoUrls,
      removePhotos: removePhotos,
      uploads: uploads,
    );
    await _reloadAfterChange(entry.planting);
  }

  /// Deletes an entry and its photos, then updates the timeline and the
  /// list. After the last entry the timeline shows "No entries yet".
  Future<void> deleteEntry(JournalEntry entry) async {
    await api.deleteEntry(entry.id);
    await _reloadAfterChange(entry.planting);
  }

  /// Deletes a plant's whole journal and returns the server's message.
  /// The plant drops out of the list, so the list loads again.
  Future<String> deleteJournal(int plantId) async {
    final message = await api.deleteJournal(plantId);
    // Opening this plant again must not show the old entries first.
    if (detail?.plant.id == plantId) detail = null;
    loadList();
    return message;
  }

  // After a change: get the plant again without the loading cards, so the
  // timeline does not flash, and reload the list, which shows the latest
  // entry and Public / Private too.
  Future<void> _reloadAfterChange(int plantId) async {
    // Any older load is now out of date.
    final asked = ++_detailAsked;
    try {
      final result = await api.plant(plantId);
      if (asked == _detailAsked) {
        detail = result;
        detailStatus = LoadStatus.success;
      }
    } on MarketFailure {
      // The change worked; the next pull to refresh fixes the screen.
    }
    notifyListeners();
    loadList();
  }

  // Leaving the Journal tab closes the provider while a load may still be
  // running; its answer must not notify a closed provider.
  bool _closed = false;

  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _searchWait?.cancel();
    super.dispose();
  }
}
