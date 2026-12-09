// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/forum/models/forum.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_widgets.dart';

enum _PostAction { answered, edit, delete }

/// A post, on the list page and at the top of the detail page.
/// Visitors only get title, topic and counts, so that is all they see.
class ForumCard extends StatelessWidget {
  const ForumCard({
    super.key,
    required this.forum,
    required this.isMember,
    required this.isOwner,
    this.full = false,
    this.onOpen,
    this.onVote,
    this.onToggleAnswered,
    this.onEdit,
    this.onDelete,
  });

  /// Longer descriptions are cut here, with "Read more".
  static const previewLength = 500;

  final Forum forum;
  final bool isMember;
  final bool isOwner;

  /// The detail page shows the whole description and has no "Read more".
  final bool full;
  final VoidCallback? onOpen;
  final VoidCallback? onVote;
  final VoidCallback? onToggleAnswered;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final author = forum.author;
    final description = forum.description ?? '';
    final cut = !full && description.length > previewLength;
    final shown = cut
        ? '${description.substring(0, previewLength).trimRight()}…'
        : description;
    final created = forum.createdAt;
    final posted = created == null
        ? ''
        : '${timeAgo(created)}${forum.isEdited == true ? ' (edited)' : ''}';
    final answers =
        forum.replyCount == 1 ? '1 answer' : '${forum.replyCount} answers';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ForumColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ForumColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (author != null)
          Row(children: [
            AuthorAvatar(initials: author.initials),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(author.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: ForumColors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 15)),
                    Text(posted,
                        style: const TextStyle(
                            color: ForumColors.body, fontSize: 13)),
                  ]),
            ),
            TopicChip(forum.topicLabel),
            if (isOwner) _menu(),
          ])
        else
          TopicChip(forum.topicLabel),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: onOpen,
          behavior: HitTestBehavior.opaque,
          child: Text(forum.title,
              style: const TextStyle(
                  color: ForumColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 17)),
        ),
        if (shown.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(shown,
              style: const TextStyle(color: ForumColors.body, height: 1.4)),
        ],
        if (cut)
          GestureDetector(
            onTap: onOpen,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Read more',
                  style: TextStyle(
                      color: ForumColors.accent, fontWeight: FontWeight.w600)),
            ),
          ),
        if (isMember && forum.image != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: full
                ? Image.network(
                    forum.image!,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    errorBuilder: (_, __, ___) => Container(
                      height: 180,
                      width: double.infinity,
                      color: ForumColors.chip,
                      child: const Center(
                        child: Icon(Icons.image_not_supported_outlined,
                            color: ForumColors.muted),
                      ),
                    ),
                  )
                : Container(
                    height: 180,
                    width: double.infinity,
                    color: ForumColors.chip,
                    child: Image.network(
                      forum.image!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.image_not_supported_outlined,
                            color: ForumColors.muted),
                      ),
                    ),
                  ),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            VoteButton(
                count: forum.voteCount, voted: forum.hasVoted, onTap: onVote),
            InkWell(
              onTap: onOpen,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.chat_bubble_outline,
                      size: 18, color: ForumColors.body),
                  const SizedBox(width: 6),
                  Text(answers,
                      style: const TextStyle(color: ForumColors.body)),
                ]),
              ),
            ),
            if (forum.isAnswered) const AnsweredBadge(),
          ],
        ),
      ]),
    );
  }

  // Only the author gets this menu.
  Widget _menu() => PopupMenuButton<_PostAction>(
        icon: const Icon(Icons.more_vert, color: ForumColors.ink),
        color: ForumColors.card,
        tooltip: 'Post options',
        onSelected: (action) {
          switch (action) {
            case _PostAction.answered:
              onToggleAnswered?.call();
            case _PostAction.edit:
              onEdit?.call();
            case _PostAction.delete:
              onDelete?.call();
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem<_PostAction>(
            value: _PostAction.answered,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (forum.isAnswered) ...[
                  const Icon(Icons.check, size: 18, color: ForumColors.ink),
                  const SizedBox(width: 8),
                ],
                const Text('Answered'),
              ],
            ),
          ),
          const PopupMenuItem(value: _PostAction.edit, child: Text('Edit')),
          const PopupMenuItem(
              value: _PostAction.delete,
              child:
                  Text('Delete', style: TextStyle(color: ForumColors.danger))
          ),
        ],
      );
}
