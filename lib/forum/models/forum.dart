import 'forum_author.dart';

/// One post as shown on the list page.
/// Visitors get only the first seven fields; the rest are null for them.
class Forum {
  final int id;
  final String title;
  final String topic; // value, e.g. "plant_care"
  final String topicLabel;
  final bool isAnswered;
  final int voteCount;
  final int replyCount;

  // Members only
  final String? description;
  final String? image; // absolute URL, or null when the post has no photo
  final ForumAuthor? author;
  final DateTime? createdAt;
  final bool? isEdited;
  final bool? userVoted;

  const Forum({
    required this.id,
    required this.title,
    required this.topic,
    required this.topicLabel,
    required this.isAnswered,
    required this.voteCount,
    required this.replyCount,
    this.description,
    this.image,
    this.author,
    this.createdAt,
    this.isEdited,
    this.userVoted,
  });

  /// True when the server sent the member fields.
  bool get isMemberView => author != null;
  bool get hasVoted => userVoted ?? false;

  /// Own-post check for showing Edit/Delete: compare with the username from /api/auth/me/.
  bool isOwnedBy(String username) => author?.username == username;

  factory Forum.fromJson(Map<String, dynamic> json) => Forum(
        id: json['id'] as int,
        title: json['title'] as String,
        topic: json['topic'] as String,
        topicLabel: json['topic_label'] as String,
        isAnswered: json['is_answered'] as bool,
        voteCount: json['vote_count'] as int,
        replyCount: json['reply_count'] as int,
        description: json['description'] as String?,
        image: json['image'] as String?,
        author: json['author'] == null
            ? null
            : ForumAuthor.fromJson(json['author'] as Map<String, dynamic>),
        createdAt: json['created_at'] == null
            ? null
            : DateTime.parse(json['created_at'] as String),
        isEdited: json['is_edited'] as bool?,
        userVoted: json['user_voted'] as bool?,
      );

  /// For updating the screen after a vote or "answered" toggle.
  Forum copyWith({bool? isAnswered, int? voteCount, bool? userVoted}) => Forum(
        id: id,
        title: title,
        topic: topic,
        topicLabel: topicLabel,
        isAnswered: isAnswered ?? this.isAnswered,
        voteCount: voteCount ?? this.voteCount,
        replyCount: replyCount,
        description: description,
        image: image,
        author: author,
        createdAt: createdAt,
        isEdited: isEdited,
        userVoted: userVoted ?? this.userVoted,
      );
}
