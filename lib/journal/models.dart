import 'dart:typed_data';

import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// Growth stage of an entry, in the order a plant goes through them.
enum Stage {
  seedling('Seedling'),
  vegetative('Vegetative'),
  flowering('Flowering'),
  fruiting('Fruiting'),
  harvested('Harvested');

  const Stage(this.label);

  final String label;

  /// The value the API uses, e.g. "fruiting".
  String get api => name;

  /// Unknown values fall back to seedling, the server's default.
  static Stage fromApi(Object? value) =>
      values.firstWhere((s) => s.name == value, orElse: () => seedling);
}

/// Plant health of an entry.
enum Health {
  healthy('Healthy'),
  attention('Needs attention'),
  pest('Pest or disease');

  const Health(this.label);

  final String label;

  String get api => name;

  static Health fromApi(Object? value) =>
      values.firstWhere((h) => h.name == value, orElse: () => healthy);
}

/// How the journal list is ordered, with the API value and the name in
/// the Sort by menu.
enum JournalSort {
  recent('recent', 'Recently updated'),
  oldest('oldest', 'Oldest update first'),
  aToZ('name', 'Plant name (A–Z)'),
  zToA('name_desc', 'Plant name (Z–A)'),
  tallest('tallest', 'Tallest first');

  const JournalSort(this.api, this.label);

  final String api;
  final String label;
}

/// One photo of an entry. [src] is a full link to the image.
class EntryPhoto {
  const EntryPhoto({required this.id, required this.src});

  factory EntryPhoto.fromJson(Json json) => EntryPhoto(
        id: json['id'] as int,
        src: json['src'] as String? ?? '',
      );

  final int id;
  final String src;
}

/// A photo picked on the phone, not sent yet. Only the name and the bytes,
/// so it works the same on Android and on Chrome.
class PhotoUpload {
  const PhotoUpload({required this.name, required this.bytes});

  final String name; // like "tomato.jpg"
  final Uint8List bytes;
}

/// One journal entry, as the API sends it.
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.planting,
    required this.date,
    required this.time,
    required this.heightCm,
    required this.stage,
    required this.health,
    required this.observation,
    this.photos = const [],
  });

  factory JournalEntry.fromJson(Json json) => JournalEntry(
        id: json['id'] as int,
        planting: json['planting'] as int,
        // "2026-10-24"
        date: DateTime.parse(json['date'] as String),
        // "07:30:00", only hours and minutes are kept
        time: (json['time'] as String? ?? '00:00').substring(0, 5),
        // a number, or a string on older servers
        heightCm: num.parse('${json['height_cm'] ?? 0}').toDouble(),
        stage: Stage.fromApi(json['stage']),
        health: Health.fromApi(json['health']),
        observation: json['observation'] as String? ?? '',
        photos: [
          for (final photo in json['photos'] as List? ?? const [])
            EntryPhoto.fromJson(photo as Json),
        ],
      );

  final int id;

  /// The plant (planting id) this entry belongs to.
  final int planting;
  final DateTime date;

  /// "HH:MM", e.g. "07:30".
  final String time;
  final double heightCm;
  final Stage stage;
  final Health health;
  final String observation;
  final List<EntryPhoto> photos;
}

/// A plant on the journal list or in the my-plants dropdown. My-plants
/// sends no entry_count or latest_entry, so those are 0 and null there.
class JournalPlant {
  const JournalPlant({
    required this.id,
    required this.name,
    required this.gardenName,
    required this.plantingDate,
    required this.isPublic,
    this.gardenId,
    this.entryCount = 0,
    this.latestEntry,
  });

  factory JournalPlant.fromJson(Json json) {
    final latest = json['latest_entry'];
    return JournalPlant(
      id: json['id'] as int,
      name: json['display_name'] as String? ?? '',
      gardenId: json['garden_id'] as int?,
      gardenName: json['garden_name'] as String? ?? '',
      plantingDate: DateTime.parse(json['planting_date'] as String),
      isPublic: json['is_public'] == true,
      entryCount: json['entry_count'] as int? ?? 0,
      latestEntry: latest is Json ? JournalEntry.fromJson(latest) : null,
    );
  }

  final int id;
  final String name;
  final String gardenName;
  final DateTime plantingDate;
  final bool isPublic;

  /// Opens the garden's page. Null when the server didn't send it.
  final int? gardenId;
  final int entryCount;
  final JournalEntry? latestEntry;
}

/// One plant with its whole timeline, from GET /api/journal/plants/<id>/.
class PlantDetail {
  const PlantDetail({
    required this.plant,
    required this.dayNumber,
    required this.growerName,
    required this.isOwner,
    required this.entries,
  });

  factory PlantDetail.fromJson(Json json) => PlantDetail(
        plant: JournalPlant.fromJson(json),
        dayNumber: json['day_number'] as int? ?? 0,
        growerName: json['grower_name'] as String? ?? '',
        isOwner: json['is_owner'] == true,
        entries: [
          for (final entry in json['entries'] as List? ?? const [])
            JournalEntry.fromJson(entry as Json),
        ],
      );

  /// Name, garden, planting date and visibility.
  final JournalPlant plant;

  /// Days since planting.
  final int dayNumber;
  final String growerName;

  /// Only the owner gets the menus, the edit buttons and the new entry button.
  final bool isOwner;

  /// Newest first, as the server sends them.
  final List<JournalEntry> entries;

  /// The newest entry, which sets the header colour. Null when there are none.
  JournalEntry? get latest => entries.isEmpty ? null : entries.first;
}

/// One page of a list: {count, page, num_pages, results}.
class JournalListPage {
  const JournalListPage({
    required this.count,
    required this.page,
    required this.numPages,
    required this.plants,
    this.stageCounts = const {},
    this.healthCounts = const {},
  });

  factory JournalListPage.fromJson(Json json) {
    // {"stage": {"seedling": 2, ...}, "health": {"healthy": 4, ...}}.
    // Only the journal list sends it; my-plants does not.
    final counts = json['counts'] as Json? ?? const {};
    final stages = counts['stage'] as Json? ?? const {};
    final healths = counts['health'] as Json? ?? const {};
    return JournalListPage(
      count: json['count'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      numPages: json['num_pages'] as int? ?? 1,
      plants: [
        for (final plant in json['results'] as List? ?? const [])
          JournalPlant.fromJson(plant as Json),
      ],
      stageCounts: {
        for (final stage in Stage.values) stage: stages[stage.api] as int? ?? 0,
      },
      healthCounts: {
        for (final health in Health.values)
          health: healths[health.api] as int? ?? 0,
      },
    );
  }

  /// All plants that match, on every page.
  final int count;
  final int page;
  final int numPages;
  final List<JournalPlant> plants;

  /// How many of the grower's plants are at each stage and health, for
  /// the numbers in the Filters sheet. They follow the search and the
  /// plant filter, not the ticked boxes.
  final Map<Stage, int> stageCounts;
  final Map<Health, int> healthCounts;
}
