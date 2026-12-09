import 'dart:async';

// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_detail_screen.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_form_screen.dart';
import 'package:urfunfarming_mobile/forum/models/forum.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/forum_topic.dart';
import 'package:urfunfarming_mobile/forum/models/paged_forums.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_card.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_widgets.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

const _sortLabels = {
  'newest': 'Newest first',
  'oldest': 'Oldest first',
  'answers': 'Most answers',
  'asked': 'Most asked',
};

const _showLabels = {
  '': 'All questions',
  'unanswered': 'Unanswered',
  'answered': 'Answered',
  'mine': 'My questions',
};

/// Forum page, shown inside the app shell.
class ForumPage extends StatefulWidget {
  const ForumPage({
    super.key,
    required this.api,
    this.onLogIn,
    this.onCreateAccount,
  });

  final ForumApi api;

  /// Called from the "Log in to interact" sheet.
  final VoidCallback? onLogIn;
  final VoidCallback? onCreateAccount;

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  String _query = '';
  String _topic = '';
  String _show = '';
  String _sort = 'newest';
  int _page = 1;

  PagedForums? _data;
  String? _error;
  bool _loading = true;
  int _ticket = 0; // only the newest request may update the screen

  List<ForumTopic>? _topics;
  Map<String, int> _topicCounts = const {}; // caches post count per topic value
  int? _allTopicsCount; // caches total post count across all topics
  String? _username;
  bool _wasMember = false;
  bool _fabExtended = true;
  final _voting = <int>{};

  bool get _member => widget.api.isLoggedIn;
  bool get _filtersActive =>
      _topic.isNotEmpty || _show.isNotEmpty || _sort != 'newest';

  @override
  void initState() {
    super.initState();
    _wasMember = _member;
    _scroll.addListener(_onScroll);
    _load();
    _loadUser();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  // The "+ New post" button is big, and shrinks to "+" at the end of the page.
  void _onScroll() {
    final p = _scroll.position;
    final extended =
        p.maxScrollExtent <= 0 || p.pixels < p.maxScrollExtent - 24;
    if (extended != _fabExtended) setState(() => _fabExtended = extended);
  }

  Future<void> _loadUser() async {
    if (!_member) {
      if (_username != null) setState(() => _username = null);
      return;
    }
    try {
      final name = await widget.api.username();
      if (mounted) setState(() => _username = name);
    } on MarketFailure {
      // Own-post menus stay hidden.
    }
  }

  Future<void> _load({int? page, bool silent = false}) async {
    final ticket = ++_ticket;
    if (page != null) _page = page;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await widget.api.list(
          query: _query, topic: _topic, show: _show, sort: _sort, page: _page);
      if (!mounted || ticket != _ticket) return;
      if (!silent && _scroll.hasClients) _scroll.jumpTo(0);
      setState(() {
        _data = data;
        _page = data.page; // the server clamps bad page numbers
        _loading = false;
        _error = null;
        _fabExtended = true;
      });
    } on MarketFailure catch (e) {
      if (!mounted || ticket != _ticket) return;
      if (silent && _data != null) {
        showSnack(context, e.message);
      } else {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  // Runs a call and shows the server's message when it fails. A failure may
  // have ended the session, so the page redraws either way.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on MarketFailure catch (e) {
      if (!mounted) return;
      showSnack(context, e.message);
      setState(() {});
    }
  }

  void _onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final trimmed = text.trim();
      if (trimmed == _query) return;
      _query = trimmed;
      _load(page: 1);
    });
  }

  void _replace(Forum updated) {
    final data = _data;
    if (data == null) return;
    setState(() => _data = PagedForums(
          count: data.count,
          page: data.page,
          numPages: data.numPages,
          results: [
            for (final f in data.results) f.id == updated.id ? updated : f
          ],
        ));
  }

  void _askToLogIn() => showLoginSheet(context,
      onLogIn: widget.onLogIn, onCreateAccount: widget.onCreateAccount);

  // ----- actions -----

  Future<void> _openFilters() async {
    try {
      _topics ??= await widget.api.topics();
      final topics = _topics!;
      final results = await Future.wait([
        widget.api.list(page: 1),
        for (final t in topics) widget.api.list(topic: t.value, page: 1),
      ]);
      _allTopicsCount = results.first.count;
      _topicCounts = {
        for (var i = 0; i < topics.length; i++)
          topics[i].value: results[i + 1].count,
      };
    } on MarketFailure catch (e) {
      if (mounted) showSnack(context, e.message);
      return;
    }
    if (!mounted) return;
    final result = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ForumColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _FilterSheet(
        topics: _topics!,
        topicCounts: _topicCounts,
        allTopicsCount: _allTopicsCount,
        member: _member,
        initial: _Filters(topic: _topic, show: _show, sort: _sort),
      ),
    );
    if (result == null) return;
    setState(() {
      _topic = result.topic;
      _show = result.show;
      _sort = result.sort;
    });
    _load(page: 1);
  }

  void _resetAll() {
    _search.clear();
    setState(() {
      _query = '';
      _topic = '';
      _show = '';
      _sort = 'newest';
    });
    _load(page: 1);
  }

  Future<void> _openDetail(Forum forum) async {
    if (!_member) {
      _askToLogIn();
      return;
    }
    await _pushDetail(forum.id);
  }

  Future<void> _pushDetail(int id) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ForumDetailScreen(
            api: widget.api,
            forumId: id,
            username: _username,
            topics: _topics)));
    if (mounted) {
      _load(silent: true); // votes, answers or the post itself changed
    }
  }

  Future<void> _newPost() async {
    final created = await Navigator.of(context).push<ForumDetail>(
        MaterialPageRoute(
            builder: (_) => ForumFormScreen(api: widget.api, topics: _topics)));
    if (created == null || !mounted) return;
    await _pushDetail(created.forum.id); // like the website, go to the new post
  }

  Future<void> _editPost(Forum forum) async {
    final saved = await Navigator.of(context).push<ForumDetail>(
        MaterialPageRoute(
            builder: (_) => ForumFormScreen(
                api: widget.api, forum: forum, topics: _topics)));
    if (saved != null && mounted) _load(silent: true);
  }

  Future<void> _vote(Forum forum) async {
    if (!_member) {
      _askToLogIn();
      return;
    }
    if (!_voting.add(forum.id)) return;
    await _run(() async {
      final result = await widget.api.toggleVote(forum.id);
      if (mounted) {
        _replace(
            forum.copyWith(voteCount: result.count, userVoted: result.voted));
      }
    });
    _voting.remove(forum.id);
  }

  Future<void> _toggleAnswered(Forum forum) => _run(() async {
        final answered = await widget.api.toggleAnswered(forum.id);
        if (!mounted) return;
        _replace(forum.copyWith(isAnswered: answered));
        // The post may no longer match an Answered / Unanswered filter.
        if (_show == 'answered' || _show == 'unanswered') _load(silent: true);
      });

  Future<void> _delete(Forum forum) async {
    final ok = await confirmDelete(context,
        title: 'Delete this post?',
        message:
            'This forum, its photos, and replies will be removed. This can’t be undone.',
        confirmLabel: 'Delete post');
    if (!ok || !mounted) return;
    await _run(() async {
      await widget.api.deleteForum(forum.id);
      if (!mounted) return;
      showSnack(context, 'Post deleted.');
      await _load();
    });
  }

  // ----- build -----

  @override
  Widget build(BuildContext context) {
    // Logged in or out since the last build (a log in on another tab, or a
    // token the server dropped): reload what this user is allowed to see.
    if (_member != _wasMember) {
      _wasMember = _member;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!_member && _show == 'mine') {
          _show = '';
        }
        _loadUser();
        _load(page: 1, silent: true);
      });
    }

    return Material(
      type: MaterialType.transparency,
      child: Stack(children: [
        RefreshIndicator(
          onRefresh: () => _load(silent: true),
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              const Text('ASK QUESTIONS & HELP OTHERS',
                  style: TextStyle(
                      color: ForumColors.ink,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      fontSize: 12)),
              const SizedBox(height: 4),
              const Text('Discussion Forum',
                  style: TextStyle(
                      color: ForumColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 28)),
              const SizedBox(height: 4),
              const Text(
                  'Ask growers a question, or share what worked for you.',
                  style: TextStyle(color: ForumColors.body)),
              const SizedBox(height: 16),
              _searchBar(),
              const SizedBox(height: 16),
              ..._content(),
            ],
          ),
        ),
        if (_member)
          Positioned(
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 16,
            child: FloatingActionButton.extended(
              heroTag: 'forum-new-post',
              isExtended: _fabExtended,
              onPressed: _newPost,
              backgroundColor: ForumColors.accent,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('New post',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
      ]),
    );
  }

  Widget _searchBar() => TextField(
        controller: _search,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        onSubmitted: (text) {
          _debounce?.cancel();
          _query = text.trim();
          _load(page: 1);
        },
        decoration: forumInputDecoration(hint: 'Search questions...').copyWith(
          prefixIcon: const Icon(Icons.search, color: ForumColors.ink),
          suffixIcon: IconButton(
            tooltip: 'Filters',
            onPressed: _openFilters,
            icon: Badge(
              smallSize: 8,
              isLabelVisible: _filtersActive,
              child: const Icon(Icons.tune, color: ForumColors.ink),
            ),
          ),
        ),
      );

  List<Widget> _content() {
    final data = _data;
    if (_loading && data == null ||
        _loading && _error == null && data != null) {
      return const [
        Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator())),
      ];
    }
    if (_error != null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(children: [
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: ForumColors.danger)),
            const SizedBox(height: 12),
            ForumButton('Try again', expand: false, onPressed: _load),
          ]),
        ),
      ];
    }
    if (data == null) return const [];

    if (data.results.isEmpty) {
      final filtered = _query.isNotEmpty || _filtersActive;
      return [
        filtered
            ? ForumEmptyState(
                title: 'No matching discussions',
                message: 'Try different words or reset the filters.',
                action: ForumButton('Reset filter',
                    outlined: true, expand: false, onPressed: _resetAll))
            : ForumEmptyState(
                title: 'No discussions yet',
                message: 'Start a forum and initiate discussions.',
                action: _member
                    ? ForumButton('New post',
                        expand: false, onPressed: _newPost)
                    : null),
      ];
    }

    return [
      for (final forum in data.results)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ForumCard(
            key: ValueKey(forum.id),
            forum: forum,
            isMember: _member,
            isOwner: _username != null && forum.isOwnedBy(_username!),
            onOpen: () => _openDetail(forum),
            onVote: () => _vote(forum),
            onToggleAnswered: () => _toggleAnswered(forum),
            onEdit: () => _editPost(forum),
            onDelete: () => _delete(forum),
          ),
        ),
      if (data.numPages > 0)
        _Pager(
            page: data.page,
            numPages: data.numPages,
            onPage: (p) => _load(page: p)),
    ];
  }
}

class _Pager extends StatelessWidget {
  const _Pager(
      {required this.page, required this.numPages, required this.onPage});

  final int page;
  final int numPages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    var last = (page + 2).clamp(1, numPages);
    final first = (last - 4).clamp(1, numPages);
    last = (first + 4).clamp(1, numPages);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            tooltip: 'Previous page',
            onPressed: page > 1 ? () => onPage(page - 1) : null,
            icon: const Icon(Icons.chevron_left)),
        for (var p = first; p <= last; p++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Material(
              color: p == page ? ForumColors.ink : ForumColors.card,
              shape: const CircleBorder(
                  side: BorderSide(color: ForumColors.border)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: p == page ? null : () => onPage(p),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Center(
                    child: Text('$p',
                        style: TextStyle(
                            color: p == page ? Colors.white : ForumColors.ink,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ),
        IconButton(
            tooltip: 'Next page',
            onPressed: page < numPages ? () => onPage(page + 1) : null,
            icon: const Icon(Icons.chevron_right)),
      ]),
    );
  }
}

class _Filters {
  const _Filters({required this.topic, required this.show, required this.sort});

  final String topic;
  final String show;
  final String sort;
}

/// Topic and Show take one choice each; Sort is a dropdown.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.topics,
    required this.topicCounts,
    this.allTopicsCount,
    required this.member,
    required this.initial,
  });

  final List<ForumTopic> topics;
  final Map<String, int> topicCounts;
  final int? allTopicsCount;
  final bool member;
  final _Filters initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _topic = widget.initial.topic;
  late String _show = widget.initial.show;
  late String _sort = widget.initial.sort;

  @override
  Widget build(BuildContext context) {
    final shows = {
      for (final entry in _showLabels.entries)
        if (entry.key != 'mine' || widget.member) entry.key: entry.value,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 20, 24, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Text('Filters',
                    style: TextStyle(
                        color: ForumColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 20))),
            IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: ForumColors.ink)),
          ]),
          const _SheetLabel('Topic'),
          _Option(
            'All topics',
            _topic.isEmpty,
            () => setState(() => _topic = ''),
            count: widget.allTopicsCount,
          ),
          for (final t in widget.topics)
            _Option(t.label, _topic == t.value,
                () => setState(() => _topic = t.value),
                count: widget.topicCounts[t.value]),
          const Divider(height: 28),
          const _SheetLabel('Show'),
          for (final entry in shows.entries)
            _Option(entry.value, _show == entry.key,
                () => setState(() => _show = entry.key)),
          const Divider(height: 28),
          const _SheetLabel('Sort by'),
          ForumDropdown<String>(
              items: _sortLabels,
              value: _sort,
              onChanged: (v) => setState(() => _sort = v ?? 'newest')),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: ForumButton('Reset filter',
                    outlined: true,
                    onPressed: () => setState(() {
                          _topic = '';
                          _show = '';
                          _sort = 'newest';
                        }))),
            const SizedBox(width: 12),
            Expanded(
                child: ForumButton('Apply',
                    onPressed: () => Navigator.of(context).pop(
                        _Filters(topic: _topic, show: _show, sort: _sort)))),
          ]),
        ]),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(text,
            style: const TextStyle(
                color: ForumColors.ink, fontWeight: FontWeight.w700)),
      );
}

class _Option extends StatelessWidget {
  const _Option(this.label, this.selected, this.onTap, {this.count});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 22,
                color: selected ? ForumColors.ink : ForumColors.muted),
            const SizedBox(width: 12),
            Expanded(
              child:
                  Text(label, style: const TextStyle(color: ForumColors.ink)),
            ),
            if (count != null)
              Text(
                '$count',
                style: const TextStyle(color: ForumColors.muted, fontSize: 13),
              ),
          ]),
        ),
      );
}
