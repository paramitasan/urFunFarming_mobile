class ForumTopic {
  final String value; // sent to the API, e.g. "plant_care"
  final String label; // shown to the user, e.g. "Plant care"

  const ForumTopic({required this.value, required this.label});

  factory ForumTopic.fromJson(Map<String, dynamic> json) => ForumTopic(
        value: json['value'] as String,
        label: json['label'] as String,
      );

  /// Reads the body of GET /api/forum/topics/
  static List<ForumTopic> listFromJson(Map<String, dynamic> json) =>
      (json['topics'] as List<dynamic>)
          .map((t) => ForumTopic.fromJson(t as Map<String, dynamic>))
          .toList();
}
