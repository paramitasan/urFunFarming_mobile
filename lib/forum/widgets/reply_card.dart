// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/forum/models/reply.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_widgets.dart';

enum _ReplyAction { edit, delete }

/// One answer. When [editing], the text becomes a field with Cancel and Save.
class ReplyCard extends StatelessWidget {
  const ReplyCard({
    super.key,
    required this.reply,
    required this.isOwner,
    required this.editing,
    required this.editController,
    required this.editError,
    required this.saving,
    required this.onVote,
    required this.onEdit,
    required this.onDelete,
    required this.onCancelEdit,
    required this.onSaveEdit,
  });

  final Reply reply;
  final bool isOwner;
  final bool editing;
  final TextEditingController editController;
  final String? editError;
  final bool saving;
  final VoidCallback? onVote;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCancelEdit;
  final VoidCallback? onSaveEdit; // null while the text is empty

  @override
  Widget build(BuildContext context) {
    final posted =
        '${timeAgo(reply.createdAt)}${reply.isEdited ? ' (edited)' : ''}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ForumColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ForumColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AuthorAvatar(initials: reply.author.initials, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reply.author.displayName,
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
          if (isOwner && !editing)
            PopupMenuButton<_ReplyAction>(
              icon: const Icon(Icons.more_vert, color: ForumColors.ink),
              color: ForumColors.card,
              tooltip: 'Answer options',
              onSelected: (action) =>
                  action == _ReplyAction.edit ? onEdit() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _ReplyAction.edit, child: Text('Edit')),
                PopupMenuItem(
                    value: _ReplyAction.delete,
                    child: Text('Delete',
                        style: TextStyle(color: ForumColors.danger))),
              ],
            ),
        ]),
        const SizedBox(height: 12),
        if (editing) ...[
          TextField(
            controller: editController,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            maxLength: 3000,
            buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
            decoration: forumInputDecoration(errorText: editError),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: ForumButton('Cancel',
                    outlined: true, onPressed: saving ? null : onCancelEdit)),
            const SizedBox(width: 12),
            Expanded(
                child: ForumButton('Save changes',
                    loading: saving, onPressed: onSaveEdit)),
          ]),
        ] else ...[
          Text(reply.body,
              style: const TextStyle(color: ForumColors.body, height: 1.4)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: VoteButton(
                count: reply.voteCount, voted: reply.userVoted, onTap: onVote),
          ),
        ],
      ]),
    );
  }
}