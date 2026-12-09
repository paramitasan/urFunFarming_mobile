class Planting {
  const Planting({
    required this.id,
    required this.gardenId,
    required this.name,
    required this.crop,
    required this.plantingDate,
    required this.growingMethod,
    required this.displayName,
    required this.method,
    required this.dayNumber,
    required this.journalEntryCount,
    required this.journalIsPublic,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
    this.photoUrl,
  });

  factory Planting.fromJson(Map<String, dynamic> json) {
    return Planting(
      id: json['id'] as int,
      gardenId: json['garden'] as int,
      name: json['name'] as String,
      crop: json['crop'] as String,
      plantingDate: DateTime.parse(json['planting_date'] as String),
      growingMethod: json['growing_method'] as String,
      displayName: json['display_name'] as String,
      method: json['method'] as String,
      dayNumber: json['day_number'] as int,
      journalEntryCount: json['journal_entry_count'] as int,
      journalIsPublic: json['journal_is_public'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      imageUrl: json['image_url'] as String?,
      photoUrl: json['photo_url'] as String?,
    );
  }

  final int id;
  final int gardenId;

  /// May be empty for older plantings. Use [displayName] in labels.
  final String name;
  final String crop;
  final DateTime plantingDate;

  /// The saved choice. [method] includes the garden fallback.
  final String growingMethod;
  final String displayName;
  final String method;
  final int dayNumber;
  final int journalEntryCount;
  final bool journalIsPublic;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? imageUrl;
  final String? photoUrl;
}
