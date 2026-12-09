import 'dart:math' as math;
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/auth/screens/profile_page.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/care/care_api.dart';
import 'package:urfunfarming_mobile/care/care_bootstrap.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/explore/screens/explore_page.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_bootstrap.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/bottom_bars.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/visitor_notice.dart';

/// Every page the shell can show. The first four are main-bar tabs; the
/// last three are grower tools.
enum AppDestination {
  home,
  market,
  forum,
  explore,
  gardens,
  journal,
  care;

  /// Home and the grower tools.
  bool get inHomeSection => switch (this) {
        home || gardens || journal || care => true,
        market || forum || explore => false,
      };

  /// The pages only a grower can open.
  bool get growerOnly => switch (this) {
        gardens || journal || care => true,
        home || market || forum || explore => false,
      };
}

/// The app frame: app bar on top, the floating bottom bar(s), and the page
/// for the current destination in between.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.marketApi});

  /// Marketplace API to use. When null the shell creates its own with
  /// createMarketApi() and closes it on dispose (tests pass a mock). Its
  /// session says who is logged in, for the whole app.
  final MarketApi? marketApi;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppDestination _current = AppDestination.home;
  bool _barHidden = false;
  // How far the page has scrolled in its current direction.
  double _drift = 0;

  // Scrolling this far down hides the top bar; this far up shows it.
  static const _scrollToToggle = 12.0;

  // One marketplace API for the whole app, so a sign-in on any page counts
  // everywhere.
  MarketApi? _ownedMarketApi;
  MarketApi get _marketApi =>
      widget.marketApi ?? (_ownedMarketApi ??= createMarketApi());
  late final _auth = AuthApi(_marketApi);
  late final _forumApi = ForumApi(_marketApi);

  // The session as last read, and the user it belongs to once loaded.
  MarketSession? _session;
  AuthUser? _user;
  bool _loadingUser = false;

  bool get _visitor => _session == null;
  bool get _grower => _user?.isGrower ?? _session?.grower ?? false;

  @override
  void initState() {
    super.initState();
    _readSession();
  }

  // The Market tab can sign in or out on its own, so the shell reads the
  // session again on every page change.
  void _readSession() {
    final session = _marketApi.session;
    final same = session?.token == _session?.token;
    _session = session;
    if (!same) _user = null;
    // Also tries again when the last load failed.
    if (session != null && _user == null && !_loadingUser) {
      _loadUser(session.token);
    }
  }

  Future<void> _loadUser(String token) async {
    _loadingUser = true;
    try {
      final user = await _auth.me();
      _loadingUser = false;
      if (!mounted) return;
      setState(() {
        if (_session?.token == token) _user = user;
        // The session may have changed while this one loaded.
        _readSession();
      });
    } on MarketFailure {
      _loadingUser = false;
      // The name from the session is enough until the next page change
      // tries again. A rejected token was dropped, so show that now.
      _syncSession();
    }
  }

  // A load or a page on top can log in or drop the session without the
  // shell knowing; this catches up.
  void _syncSession() {
    if (!mounted) return;
    if (_marketApi.session?.token != _session?.token) setState(_readSession);
  }

  Future<void> _logIn() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => LoginPage(api: _marketApi, onLoggedIn: _syncSession),
      ),
    );
    if (mounted) setState(_readSession);
  }

  Future<void> _createAccount({bool grower = false, bool buyer = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => RegisterPage(
          api: _marketApi,
          grower: grower,
          buyer: buyer,
          onLoggedIn: _syncSession,
        ),
      ),
    );
    if (mounted) setState(_readSession);
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProfilePage(api: _marketApi)),
    );
    if (!mounted) return;
    _drift = 0;
    setState(() {
      // Back from the page with the bars up, whatever the scroll was.
      _barHidden = false;
      // A save may have changed the name or roles, so load the user again.
      _user = null;
      // The page may have found the session over, or deleted the account.
      _readSession();
      if (_visitor) _current = AppDestination.home;
    });
  }

  // Back to a visitor on Home. The session is gone even when the server
  // cannot be reached.
  Future<void> _logOut() async {
    try {
      await _marketApi.logout();
    } on MarketFailure {
      // Nothing to show: the app forgot the token either way.
    }
    if (!mounted) return;
    _drift = 0;
    setState(() {
      _current = AppDestination.home;
      _barHidden = false;
      _readSession();
    });
  }

  // One care API as well. All of /api/care/ is grower-only, and the app's
  // single sign-in lives in MarketApi, so care reads the token from there
  // and hands a rejected one back, so the bars fall to visitor like elsewhere.
  CareApi? _ownedCareApi;
  CareApi get _careApi => _ownedCareApi ??= createCareApi(
      readToken: () => _marketApi.session?.token,
      onUnauthorized: (token) {
        if (_marketApi.session?.token == token) _marketApi.session = null;
        _syncSession();
      });

  @override
  void dispose() {
    _ownedMarketApi?.client.close();
    _ownedCareApi?.client.close();
    super.dispose();
  }

  void _select(AppDestination destination) {
    if (destination == _current) return;
    _drift = 0;
    setState(() {
      _current = destination;
      _barHidden = false;
      _readSession();
    });
  }

  // Scrolling down hides the top bar until the page scrolls up a little.
  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is! ScrollUpdateNotification) return false;
    final metrics = n.metrics;
    if (metrics.pixels <= metrics.minScrollExtent) {
      _drift = 0;
      _setBarHidden(false);
      return false;
    }
    // Only the part inside the page's ends counts, not the bounce past them.
    double inside(double pixels) => math.min(
          math.max(pixels, metrics.minScrollExtent),
          metrics.maxScrollExtent,
        );
    final delta =
        inside(metrics.pixels) - inside(metrics.pixels - (n.scrollDelta ?? 0));
    if (delta == 0) return false;
    if (delta.sign != _drift.sign) _drift = 0;
    _drift += delta;
    if (_drift > _scrollToToggle) _setBarHidden(true);
    if (_drift < -_scrollToToggle) _setBarHidden(false);
    return false;
  }

  // A page that got too short to scroll, or is back at its top, shows the
  // bar again, since nothing else could bring it back.
  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final metrics = n.metrics;
    if (metrics.maxScrollExtent <= metrics.minScrollExtent ||
        metrics.pixels <= metrics.minScrollExtent) {
      _drift = 0;
      _setBarHidden(false);
    }
    return false;
  }

  void _setBarHidden(bool hidden) {
    if (hidden != _barHidden) setState(() => _barHidden = hidden);
  }

  Widget _page() {
    return switch (_current) {
      AppDestination.home => HomePage(
          // Visitors get the hero instead of the growing tools.
          isGrower: _grower,
          onOpen: _select,
          onCreateAccount: _createAccount,
          userName: _visitor ? null : _user?.displayName ?? _session!.name,
          roles: _user?.roles ?? '',
          marketApi: _marketApi,
          onSessionCheck: _syncSession,
          user: _user,
          onOpenProfile: _openProfile,
        ),
      AppDestination.market => _AboveBars(child: MarketScreen(api: _marketApi)),
      AppDestination.forum => ForumPage(
          api: _forumApi,
          onLogIn: _logIn,
          onCreateAccount: _createAccount,
        ),
      AppDestination.explore => const ExplorePage(),
      AppDestination.gardens => const GardensPage(),
      AppDestination.journal => JournalPage(api: _marketApi),
      AppDestination.care => CarePage(api: _careApi),
    };
  }

  // A visitor gets the view-only chip above every page except Home and the
  // marketplace, which has its own sign-in.
  Widget _body() {
    final page = KeyedSubtree(key: ValueKey(_current), child: _page());
    final chip = _visitor &&
        _current != AppDestination.home &&
        _current != AppDestination.market;
    if (!chip) return page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: VisitorNotice(),
        ),
        Expanded(child: page),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Logged out, or not a grower after all: back to Home.
    if (_current.growerOnly && !_grower) _current = AppDestination.home;
    return Scaffold(
      // Pages scroll behind the bars.
      extendBody: true,
      // MarketScreen brings its own Scaffold and app bar (with Sign in /
      // Sign out), so the shell hides its app bar there to avoid two bars.
      appBar: _current == AppDestination.market
          ? null
          : AppBar(
              titleSpacing: 20,
              title: Image.asset(
                'assets/images/logo.png',
                height: 40,
                semanticLabel: 'UrFunFarming',
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: _visitor
                      ? _LogInButton(onPressed: _logIn)
                      : ProfileMenuButton(
                          userName: _user?.displayName ?? _session!.name,
                          roles: _user?.roles ?? '',
                          onProfile: _openProfile,
                          onLogOut: _logOut,
                        ),
                ),
              ],
            ),
      body: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          // Lets any page ask a visitor to log in (requireLogin).
          child: LoginGate(
            api: _marketApi,
            onSessionChange: _syncSession,
            child: _body(),
          ),
        ),
      ),
      bottomNavigationBar: BottomBars(
        current: _current,
        onSelect: _select,
        // Only growers get the tools, as on the website.
        showTools: _grower && _current.inHomeSection,
        hidden: _barHidden,
      ),
    );
  }
}

/// Tells a page with its own Scaffold how much of the bottom the floating
/// bars cover, so its floating button sits above them, not under.
class _AboveBars extends StatelessWidget {
  const _AboveBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        viewPadding: media.viewPadding.copyWith(bottom: media.padding.bottom),
      ),
      child: child,
    );
  }
}

/// Figma: App bar, Auth=Visitor.
class _LogInButton extends StatelessWidget {
  const _LogInButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: const StadiumBorder(),
        side: BorderSide(color: colors.outline, width: 1.5),
        backgroundColor: colors.surfaceContainerLowest,
        foregroundColor: colors.onSurface,
        // Merged so the label keeps the theme's Poppins.
        textStyle:
            Theme.of(context).textTheme.labelLarge!.merge(AppText.button),
      ),
      child: const Text('Log in'),
    );
  }
}
