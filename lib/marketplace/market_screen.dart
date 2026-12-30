// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'market_api.dart';
import 'forms.dart';
import 'listing_detail.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/theme.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key, required this.api, this.drawer});
  final MarketApi api;
  final Widget? drawer;
  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final search = TextEditingController();
  bool mine = false;
  int page = 1;
  Map<String, String> filters = {};
  late Future<MarketPage> pending;
  // The token the list was last loaded with.
  String? _token;
  @override
  void initState() {
    super.initState();
    pending = fetch();
  }

  // The shell rebuilds this page after a log in from the top bar. Load the
  // list again when the token is a different one.
  @override
  void didUpdateWidget(MarketScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.api.session?.token == _token) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.api.session?.token == _token) return;
      if (widget.api.session == null && mine) {
        switchFeed(false);
      } else {
        refresh(first: true);
      }
    });
  }

  // Lets the shell's top bar catch up when the session changed here.
  void _tellShell() {
    if (!mounted) return;
    context.getInheritedWidgetOfExactType<LoginGate>()?.onSessionChange();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<MarketPage> fetch() async {
    final hadSession = widget.api.session != null;
    _token = widget.api.session?.token;
    try {
      return await widget.api.catalog(mine: mine, page: page, filters: filters);
    } on MarketFailure catch (e) {
      if (e.status == 401 &&
          hadSession &&
          widget.api.session == null &&
          mounted) {
        setState(() {
          mine = false;
          page = 1;
          filters = {};
          search.clear();
        });
      }
      rethrow;
    } finally {
      // Not only on errors: the public list still loads after a rejected
      // token was dropped. The user may also have left the page by now.
      if (mounted) {
        if (widget.api.session == null) _token = null;
        _tellShell();
      }
    }
  }

  void refresh({bool first = false}) => setState(() {
        if (first) page = 1;
        pending = fetch();
      });
  void switchFeed(bool next) {
    mine = next;
    filters = {};
    search.clear();
    refresh(first: true);
  }

  Future<void> account() async {
    if (widget.api.session == null) {
      final ok = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => SignInPage(widget.api)));
      if (mounted && ok == true) refresh(first: true);
    } else {
      try {
        await widget.api.logout();
      } on MarketFailure catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Signed out on this device. ${e.message}')));
        }
      }
      if (mounted) switchFeed(false);
    }
  }

  Future<void> filter() async {
    final result = await Navigator.push<Map<String, String>>(context,
        MaterialPageRoute(builder: (_) => FilterPage(filters, mine: mine)));
    if (mounted && result != null) {
      final q = search.text.trim();
      filters = {...result, if (q.isNotEmpty) 'q': q};
      refresh(first: true);
    }
  }

  void searchNow() {
    final q = search.text.trim();
    if (q.isEmpty) {
      filters.remove('q');
    } else {
      filters['q'] = q;
    }
    refresh(first: true);
  }

  Future<void> open(Harvest h) async {
    await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => ListingDetail(widget.api, h.id)));
    if (!mounted) return;
    if (widget.api.session == null && mine) {
      switchFeed(false);
    } else {
      refresh();
    }
    _tellShell();
  }

  Future<void> create() async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => EditHarvest(widget.api)));
    if (!mounted) return;
    if (ok == true) {
      switchFeed(true);
    } else if (widget.api.session == null) {
      switchFeed(false);
    }
    _tellShell();
  }

  /// White rounded box with the filter button inside, like the forum's.
  Widget _searchBox() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        borderSide: BorderSide(color: color, width: 1.5));
    // The hint goes away while typing, so screen readers get a label then.
    return ListenableBuilder(
        listenable: search,
        builder: (context, child) => Semantics(
            label: search.text.isEmpty ? null : 'Search harvests',
            child: child),
        child: TextField(
            controller: search,
            maxLength: 120,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => searchNow(),
            decoration: InputDecoration(
                hintText: 'Search harvests',
                hintStyle: const TextStyle(color: AppColors.muted),
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                enabledBorder: border(AppColors.border),
                focusedBorder: border(AppColors.forest),
                prefixIcon: IconButton(
                    tooltip: 'Search',
                    onPressed: searchNow,
                    icon: const Icon(Icons.search, color: AppColors.forest)),
                suffixIcon: IconButton(
                    tooltip: 'Filter harvests',
                    onPressed: filter,
                    icon: const Icon(Icons.tune, color: AppColors.forest)))));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.api.session;
    // In the app shell the shell's own top bar is used.
    final inShell =
        context.dependOnInheritedWidgetOfExactType<LoginGate>() != null;
    final wide = MediaQuery.sizeOf(context).width >= 640;
    final inset = wide ? 40.0 : 20.0;
    return Scaffold(
        drawer: widget.drawer,
        appBar: inShell
            ? null
            : AppBar(title: const Text('urFunFarming'), actions: [
                TextButton.icon(
                    onPressed: account,
                    icon: Icon(s == null ? Icons.login : Icons.logout),
                    label: Text(s == null ? 'Sign in' : 'Sign out')),
                const SizedBox(width: 6)
              ]),
        floatingActionButton: s?.grower == true
            ? FloatingActionButton.extended(
                onPressed: create,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                icon: const Icon(Icons.add),
                label: const Text('Post a harvest',
                    style: TextStyle(fontWeight: FontWeight.w600)))
            : null,
        body: SafeArea(
            bottom: false,
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: RefreshIndicator(
                        onRefresh: () async {
                          refresh();
                          try {
                            await pending;
                          } on MarketFailure {/* shown in the body */}
                        },
                        child: ListView(
                            padding: EdgeInsets.fromLTRB(
                                inset,
                                wide ? 28 : 20,
                                inset,
                                100 + MediaQuery.paddingOf(context).bottom),
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              _MarketHeading(wide: wide),
                              const SizedBox(height: 28),
                              if (s != null)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Wrap(spacing: 8, children: [
                                      ChoiceChip(
                                          label: const Text('Explore'),
                                          selected: !mine,
                                          onSelected: (_) => switchFeed(false)),
                                      ChoiceChip(
                                          label: const Text('My listings'),
                                          selected: mine,
                                          onSelected: (_) => switchFeed(true))
                                    ])),
                              _searchBox(),
                              gap(),
                              FutureBuilder<MarketPage>(
                                  future: pending,
                                  builder: (context, snap) {
                                    if (snap.connectionState !=
                                        ConnectionState.done) {
                                      return const Padding(
                                          padding: EdgeInsets.all(36),
                                          child: Center(
                                              child:
                                                  CircularProgressIndicator()));
                                    }
                                    if (snap.hasError) {
                                      return Column(children: [
                                        ErrorText(snap.error.toString()),
                                        TextButton(
                                            onPressed: () {
                                              if (mine &&
                                                  widget.api.session == null) {
                                                switchFeed(false);
                                              } else {
                                                refresh();
                                              }
                                            },
                                            child: const Text('Retry'))
                                      ]);
                                    }
                                    final data = snap.requireData;
                                    return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 8),
                                              child: Text(
                                                  '${mine ? 'My listings' : 'Explore'} · ${data.count} ${data.count == 1 ? 'harvest' : 'harvests'}',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium)),
                                          if (data.listings.isEmpty)
                                            const Padding(
                                                padding: EdgeInsets.symmetric(
                                                    vertical: 28),
                                                child: Text(
                                                    'No harvests found. Try another search or adjust your filters.')),
                                          for (final h in data.listings)
                                            HarvestCard(h,
                                                onTap: () => open(h)),
                                          if (data.pages > 1)
                                            Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  IconButton(
                                                      tooltip: 'Previous page',
                                                      onPressed: data.page > 1
                                                          ? () {
                                                              page =
                                                                  data.page - 1;
                                                              refresh();
                                                            }
                                                          : null,
                                                      icon: const Icon(
                                                          Icons.chevron_left)),
                                                  Text(
                                                      'Page ${data.page} of ${data.pages}'),
                                                  IconButton(
                                                      tooltip: 'Next page',
                                                      onPressed: data.page <
                                                              data.pages
                                                          ? () {
                                                              page =
                                                                  data.page + 1;
                                                              refresh();
                                                            }
                                                          : null,
                                                      icon: const Icon(
                                                          Icons.chevron_right))
                                                ])
                                        ]);
                                  })
                            ]))))));
  }
}

/// The page title, in the same style as Explore gardens.
class _MarketHeading extends StatelessWidget {
  const _MarketHeading({required this.wide});
  final bool wide;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('GROWN LOCALLY. SHARED LOCALLY.',
            style: AppText.labelSmall
                .copyWith(color: AppColors.muted, letterSpacing: 1.6)),
        gap(),
        Semantics(
            header: true,
            child: Text('Harvest Marketplace',
                style: AppText.h1.copyWith(
                    color: AppColors.forest, fontSize: wide ? 44 : 32))),
        const SizedBox(height: 10),
        Text('Find fresh produce from growers in your neighbourhood.',
            style: AppText.body.copyWith(
                fontSize: wide ? 18 : 16,
                color: AppColors.muted,
                height: 1.45)),
      ]);
}

class HarvestCard extends StatelessWidget {
  const HarvestCard(this.harvest, {super.key, required this.onTap});
  final Harvest harvest;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final h = harvest;
    final c = h.value('category');
    final icon = c == 'fruits'
        ? Icons.apple_outlined
        : c == 'herbs'
            ? Icons.eco_outlined
            : Icons.grass;
    final color = c == 'fruits'
        ? AppColors.market
        : c == 'herbs'
            ? AppColors.gardens
            : AppColors.journal;
    // The app's card look (see AppCardStyle in theme.dart). It is null in
    // the standalone preview (main_marketplace.dart, harvestTheme), which
    // never had a card theme, so the card keeps Flutter's default look there.
    final style = Theme.of(context).extension<AppCardStyle>();
    return Card(
        color: AppColors.surface,
        elevation: style == null ? null : 0,
        surfaceTintColor: style == null ? null : Colors.transparent,
        shape: style?.shape,
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                      width: 56,
                      height: 68,
                      decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(icon, color: AppColors.forest, size: 30)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('${titleCase(c)} · ${h.value('status_label')}',
                            style: Theme.of(context).textTheme.labelSmall),
                        Text(h.value('title'),
                            style: Theme.of(context).textTheme.titleMedium),
                        Text("${h.value('area')}, ${h.value('city')}",
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(priceLine(h),
                            style: const TextStyle(
                                color: AppColors.forest,
                                fontWeight: FontWeight.bold)),
                      ])),
                  const Icon(Icons.chevron_right)
                ]))));
  }
}

String priceLine(Harvest h) => h.value('price_label') == 'Free'
    ? 'Free'
    : '${h.value('price_label')} / ${h.value('price_unit_label')}';
