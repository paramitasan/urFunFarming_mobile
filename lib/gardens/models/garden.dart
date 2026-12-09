class GardenOwner {
  const GardenOwner({
    required this.username,
    required this.displayName,
    required this.area,
    required this.memberSince,
  });

  factory GardenOwner.fromJson(Map<String, dynamic> json) {
    return GardenOwner(
      username: json['username'] as String,
      displayName: json['display_name'] as String,
      area: json['area'] as String,
      memberSince: DateTime.parse(json['member_since'] as String),
    );
  }

  final String username;
  final String displayName;
  final String area;
  final DateTime memberSince;
}

class Garden {
  const Garden({
    required this.id,
    required this.name,
    required this.location,
    required this.growingMethod,
    required this.publicSummary,
    required this.isPublic,
    required this.owner,
    required this.plantingCount,
    required this.createdAt,
    required this.updatedAt,
    this.privateNotes,
    this.imageUrl,
    this.photoUrl,
  });

  factory Garden.fromJson(Map<String, dynamic> json) {
    return Garden(
      id: json['id'] as int,
      name: json['name'] as String,
      location: json['location'] as String,
      growingMethod: json['growing_method'] as String,
      publicSummary: json['public_summary'] as String,
      isPublic: json['is_public'] as bool,
      owner: GardenOwner.fromJson(json['owner'] as Map<String, dynamic>),
      plantingCount: json['planting_count'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      privateNotes: json['private_notes'] as String?,
      imageUrl: json['image_url'] as String?,
      photoUrl: json['photo_url'] as String?,
    );
  }

  final int id;
  final String name;
  final String location;
  final String growingMethod;
  final String publicSummary;
  final bool isPublic;
  final GardenOwner owner;
  final int plantingCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? privateNotes;
  final String? imageUrl;

  /// The link field from the owner endpoint. [imageUrl] may also be an upload.
  final String? photoUrl;
}
