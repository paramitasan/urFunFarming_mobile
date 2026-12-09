class PlantJournal {
  const PlantJournal({
    required this.displayName,
    required this.gardenName,
    required this.plantingDate,
    required this.dayNumber,
    required this.isOwner,
    required this.isPublic,
    required this.entries,
  });

  factory PlantJournal.fromJson(Map<String, dynamic> json) {
    final isOwner = json['is_owner'] as bool;
    final isPublic = json['is_public'] as bool;
    return PlantJournal(
      displayName: json['display_name'] as String,
      gardenName: json['garden_name'] as String,
      plantingDate: DateTime.parse(json['planting_date'] as String),
      dayNumber: json['day_number'] as int,
      isOwner: isOwner,
      isPublic: isPublic,
      entries: isOwner || isPublic
          ? List.unmodifiable(
              (json['entries'] as List)
                  .cast<Map<String, dynamic>>()
                  .map(PlantJournalEntry.fromJson),
            )
          : const [],
    );
  }

  final String displayName;
  final String gardenName;
  final DateTime plantingDate;
  final int dayNumber;
  final bool isOwner;
  final bool isPublic;
  final List<PlantJournalEntry> entries;
}

class PlantJournalEntry {
  const PlantJournalEntry({
    required this.id,
    required this.date,
    required this.time,
    required this.heightCm,
    required this.stage,
    required this.health,
    required this.observation,
    required this.photoUrls,
  });

  factory PlantJournalEntry.fromJson(Map<String, dynamic> json) {
    return PlantJournalEntry(
      id: json['id'] as int,
      date: DateTime.parse(json['date'] as String),
      time: json['time'] as String,
      heightCm: json['height_cm'] as num,
      stage: json['stage_label'] as String,
      health: json['health_label'] as String,
      observation: json['observation'] as String,
      photoUrls: List.unmodifiable(
        (json['photos'] as List)
            .cast<Map<String, dynamic>>()
            .map((photo) => photo['src'] as String)
            .where((url) => url.isNotEmpty),
      ),
    );
  }

  final int id;
  final DateTime date;
  final String time;
  final num heightCm;
  final String stage;
  final String health;
  final String observation;
  final List<String> photoUrls;
}
