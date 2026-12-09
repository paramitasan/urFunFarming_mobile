// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/forum/forms/reply_form_data.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_form_screen.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/forum_topic.dart';
import 'package:urfunfarming_mobile/forum/models/reply.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_card.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_widgets.dart';
import 'package:urfunfarming_mobile/forum/widgets/reply_card.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

const _replySorts = {
  'best': 'Best first',
  'oldest': 'Oldest first',
  'newest': 'Newest first',
};

/// A post and its answers. Members only. Pops with true when the post was
/// deleted here.
class ForumDetailScreen extends StatefulWidget {
  const ForumDetailScreen({
    super.key,
    required this.api,
    required this.forumId,
    this.username,
    this.topics,
  });

  final ForumApi api;
  final int forumId;
  final String? username;
  final List<ForumTopic>? topics;

  @override
  State<ForumDetailScreen> createState() => _ForumDetailScreenState();
}

class _ForumDetailScreenState extends State<ForumDetailScreen> {
  ForumDetail? _detail;
  String? _error;
  bool _loading = true;
  String _sort = 'best';
  String? _username;

  final _reply = TextEditingController();
  String? _replyError;
  bool _posting = false;

  int? _editingId;
  final _editText = TextEditingController();
  String? _editError;
  bool _savingEdit = false;

  final _busy = <String>{}; // vote calls in flight, to ignore double taps

  @override
  void initState() {
    super.initState();
    _username = widget.username;
    _reply.addListener(() => setState(() {}));
    _editText.addListener(() => setState(() {}));
    _load();
    if (_username == null) _fetchUser();
  }

  @override
  void dispose() {
    _reply.dispose();
    _editText.dispose();
    super.dispose();
  }

  Future<void> _fetchUser() async {
    try {
      final name = await widget.api.username();
      if (mounted) setState(() => _username = name);
    } on MarketFailure {
      // Buttons for own posts simply stay hidden.
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final detail = await widget.api.detail(widget.forumId, sort: _sort);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _error = null;
      });
    } on MarketFailure catch (e) {
      if (!mounted) return;
      if (silent && _detail != null) {
        showSnack(context, e.message);
      } else {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on MarketFailure catch (e) {
      if (!mounted) return;
      showSnack(context, e.message);
    }
  }

  bool _isMine(String author) => _username != null && author == _username;

  // ----- post -----

  Future<void> _votePost() async {
    final detail = _detail;
    if (detail == null || !_busy.add('post')) return;
    await _run(() async {
      final result = await widget.api.toggleVote(detail.forum.id);
      if (!mounted) return;
      setState(() => _detail = _detail?.copyWith(
          forum: _detail!.forum
              .copyWith(voteCount: result.count, userVoted: result.voted)));
    });
    _busy.remove('post');
  }

  Future<void> _toggleAnswered() async {
    final detail = _detail;
    if (detail == null) return;
    await _run(() async {
      final answered = await widget.api.toggleAnswered(detail.forum.id);
      if (!mounted) return;
      setState(() => _detail = _detail?.copyWith(
          forum: _detail!.forum.copyWith(isAnswered: answered)));
    });
  }

  Future<void> _editPost() async {
    final detail = _detail;
    if (detail == null) return;
    final saved = await Navigator.of(context).push<ForumDetail>(
        MaterialPageRoute(
            builder: (_) => ForumFormScreen(
                api: widget.api, forum: detail.forum, topics: widget.topics)));
    if (saved != null && mounted) _load(silent: true);
  }

  Future<void> _deletePost() async {
    final detail = _detail;
    if (detail == null) return;
    final ok = await confirmDelete(context,
        title: 'Delete this post?',
        message:
            'This forum, its photos, and replies will be removed. This can’t be undone.',
        confirmLabel: 'Delete post');
    if (!ok || !mounted) return;
    await _run(() async {
      await widget.api.deleteForum(detail.forum.id);
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  // ----- replies -----

  Future<void> _postReply() async {
    final form = ReplyFormData(body: _reply.text);
    final problem = form.validate();
    if (problem != null) {
      setState(() => _replyError = problem);
      return;
    }
    setState(() {
      _replyError = null;
      _posting = true;
    });
    try {
      await widget.api.createReply(widget.forumId, form);
      if (!mounted) return;
      _reply.clear();
      setState(() => _posting = false);
      await _load(silent: true);
    } on FormFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _posting = false;
        _replyError = e['body'] ?? e.message;
      });
    } on MarketFailure catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      showSnack(context, e.message);
    }
  }

  void _startEdit(Reply reply) {
    _editText.text = reply.body;
    setState(() {
      _editingId = reply.id;
      _editError = null;
    });
  }

  void _cancelEdit() => setState(() {
        _editingId = null;
        _editError = null;
      });

  Future<void> _saveEdit(Reply reply) async {
    final form = ReplyFormData(body: _editText.text);
    final problem = form.validate();
    if (problem != null) {
      setState(() => _editError = problem);
      return;
    }
    // Nothing changed: no request, so "(edited)" is not added.
    if (_editText.text.trim() == reply.body) {
      _cancelEdit();
      return;
    }
    setState(() {
      _editError = null;
      _savingEdit = true;
    });
    try {
      final saved = await widget.api.updateReply(reply.id, form);
      if (!mounted) return;
      setState(() {
        _savingEdit = false;
        _editingId = null;
        final detail = _detail;
        if (detail != null) {
          _detail = detail.copyWith(replies: [
            for (final r in detail.replies) r.id == saved.id ? saved : r,
          ]);
        }
      });
    } on FormFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _savingEdit = false;
        _editError = e['body'] ?? e.message;
      });
    } on MarketFailure catch (e) {
      if (!mounted) return;
      setState(() => _savingEdit = false);
      showSnack(context, e.message);
    }
  }

  Future<void> _deleteReply(Reply reply) async {
    final ok = await confirmDelete(context,
        title: 'Delete this reply?',
        message: 'This reply will be removed. This can’t be undone.',
        confirmLabel: 'Delete reply');
    if (!ok || !mounted) return;
    await _run(() async {
      await widget.api.deleteReply(reply.id);
      if (!mounted) return;
      if (_editingId == reply.id) _editingId = null;
      await _load(silent: true);
    });
  }

  Future<void> _voteReply(Reply reply) async {
    if (!_busy.add('reply-${reply.id}')) return;
    await _run(() async {
      final result = await widget.api.toggleReplyVote(reply.id);
      if (!mounted) return;
      setState(() {
        final detail = _detail;
        if (detail == null) return;
        // Updated in place, so the list does not jump while someone votes.
        _detail = detail.copyWith(replies: [
          for (final r in detail.replies)
            r.id == reply.id
                ? r.copyWith(voteCount: result.count, userVoted: result.voted)
                : r,
        ]);
      });
    });
    _busy.remove('reply-${reply.id}');
  }

  // ----- build -----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ForumColors.background,
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    final detail = _detail;
    if (detail == null) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        BackLink('Back to forum', onTap: () => Navigator.of(context).pop()),
        const SizedBox(height: 40),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else
          Column(children: [
            Text(_error ?? 'Something went wrong.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: ForumColors.danger)),
            const SizedBox(height: 12),
            ForumButton('Try again', expand: false, onPressed: _load),
          ]),
      ]);
    }

    final forum = detail.forum;
    final count = detail.replies.length;
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          BackLink('Back to forum', onTap: () => Navigator.of(context).pop()),
          const SizedBox(height: 12),
          ForumCard(
            forum: forum,
            isMember: true,
            isOwner: _username != null && forum.isOwnedBy(_username!),
            full: true,
            onVote: _votePost,
            onToggleAnswered: _toggleAnswered,
            onEdit: _editPost,
            onDelete: _deletePost,
          ),
          const SizedBox(height: 16),
          _replyForm(),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: Text(count == 1 ? '1 answer' : '$count answers',
                    style: const TextStyle(
                        color: ForumColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 18))),
            SizedBox(
              width: 170,
              child: ForumDropdown<String>(
                items: _replySorts,
                value: _sort,
                onChanged: (value) {
                  if (value == null || value == _sort) return;
                  setState(() => _sort = value);
                  _load(silent: true);
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          if (detail.replies.isEmpty)
            const ForumEmptyState(
                title: 'No answers yet',
                message: 'Be the first to share your thoughts.')
          else
            for (final reply in detail.replies)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ReplyCard(
                  key: ValueKey(reply.id),
                  reply: reply,
                  isOwner: _isMine(reply.author.username),
                  editing: _editingId == reply.id,
                  editController: _editText,
                  editError: _editError,
                  saving: _savingEdit,
                  onVote: () => _voteReply(reply),
                  onEdit: () => _startEdit(reply),
                  onDelete: () => _deleteReply(reply),
                  onCancelEdit: _cancelEdit,
                  onSaveEdit: _editText.text.trim().isEmpty || _savingEdit
                      ? null
                      : () => _saveEdit(reply),
                ),
              ),
        ],
      ),
    );
  }

  Widget _replyForm() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ForumColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: ForumColors.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your answer',
              style: TextStyle(
                  color: ForumColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 17)),
          const SizedBox(height: 12),
          TextField(
            controller: _reply,
            minLines: 4,
            maxLines: 8,
            maxLength: ReplyFormData.bodyMaxLength,
            buildCounter: (_,
                    {required currentLength, required isFocused, maxLength}) =>
                null,
            decoration: forumInputDecoration(
                hint: 'Share your thoughts....', errorText: _replyError),
            onChanged: (_) {
              if (_replyError != null) setState(() => _replyError = null);
            },
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ForumButton('Post answer',
                expand: false,
                loading: _posting,
                // Not clickable while the box is empty
                onPressed: _reply.text.trim().isEmpty ? null : _postReply),
          ),
        ]),
      );
}
