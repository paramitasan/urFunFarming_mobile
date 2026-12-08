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
