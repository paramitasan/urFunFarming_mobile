class ForumAuthor {
  final String username;
  final String displayName;
  final String initials;

  const ForumAuthor({
    required this.username,
    required this.displayName,
    required this.initials,
  });

  factory ForumAuthor.fromJson(Map<String, dynamic> json) => ForumAuthor(
        username: json['username'] as String,
        displayName: json['display_name'] as String,
        initials: json['initials'] as String,
      );
}
