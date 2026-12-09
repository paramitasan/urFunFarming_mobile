import 'forum_author.dart';

class Reply {
  final int id;
  final String body;
  final ForumAuthor author;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isEdited;
  final int voteCount;
  final bool userVoted;

  const Reply({
    required this.id,
    required this.body,
    required this.author,
    required this.createdAt,
    required this.updatedAt,
    required this.isEdited,
    required this.voteCount,
    required this.userVoted,
  });

  bool isOwnedBy(String username) => author.username == username;

  factory Reply.fromJson(Map<String, dynamic> json) => Reply(
        id: json['id'] as int,
        body: json['body'] as String,
        author: ForumAuthor.fromJson(json['author'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        isEdited: json['is_edited'] as bool,
        voteCount: json['vote_count'] as int,
        userVoted: json['user_voted'] as bool,
      );

  Reply copyWith({int? voteCount, bool? userVoted}) => Reply(
        id: id,
        body: body,
        author: author,
        createdAt: createdAt,
        updatedAt: updatedAt,
        isEdited: isEdited,
        voteCount: voteCount ?? this.voteCount,
        userVoted: userVoted ?? this.userVoted,
      );
}
