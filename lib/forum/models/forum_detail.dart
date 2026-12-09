import 'forum.dart';
import 'reply.dart';

/// Response of GET /api/forum/<id>/ : the post plus its replies, already sorted.
class ForumDetail {
  final Forum forum;
  final DateTime updatedAt;
  final List<Reply> replies;

  const ForumDetail({
    required this.forum,
    required this.updatedAt,
    required this.replies,
  });

  /// Also reads the responses of create and edit (they return the same shape).
  factory ForumDetail.fromJson(Map<String, dynamic> json) => ForumDetail(
        forum: Forum.fromJson(json),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        replies: (json['replies'] as List<dynamic>)
            .map((r) => Reply.fromJson(r as Map<String, dynamic>))
            .toList(),
      );

  ForumDetail copyWith({Forum? forum, List<Reply>? replies}) => ForumDetail(
        forum: forum ?? this.forum,
        updatedAt: updatedAt,
        replies: replies ?? this.replies,
      );
}
