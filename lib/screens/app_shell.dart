import 'dart:math' as math;
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/care/screens/care_page.dart';
import 'package:urfunfarming_mobile/config.dart';
import 'package:urfunfarming_mobile/explore/screens/explore_page.dart';
import 'package:urfunfarming_mobile/forum/screens/forum_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/gardens_page.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_bootstrap.dart';
import 'package:urfunfarming_mobile/marketplace/market_screen.dart';
import 'package:urfunfarming_mobile/screens/home.dart';
import 'package:urfunfarming_mobile/widgets/bottom_bars.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';

// TODO: replace with the logged-in user once login exists.
const sampleUserName = 'Muhamad Idris';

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
}

/// The app frame: app bar on top, the floating bottom bar(s), and the page
/// for the current destination in between.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.isGrower = previewAsGrower, this.marketApi});

  /// Growers also get the grower tools (gardens, journal, care).
  final bool isGrower;

  /// Marketplace API to use. When null the shell creates its own with
  /// createMarketApi() and closes it on dispose (tests pass a mock).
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

  // One marketplace API for the whole app, created the first time Market
  // opens, so the saved sign-in survives switching tabs.
  MarketApi? _ownedMarketApi;
  MarketApi get _marketApi =>
      widget.marketApi ?? (_ownedMarketApi ??= createMarketApi());

  @override
  void dispose() {
    _ownedMarketApi?.client.close();
    super.dispose();
  }

  void _select(AppDestination destination) {
    if (destination == _current) return;
    _drift = 0;
    setState(() {
      _current = destination;
      _barHidden = false;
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
    final delta = inside(metrics.pixels) -
        inside(metrics.pixels - (n.scrollDelta ?? 0));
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
          isGrower: widget.isGrower,
          onOpen: _select,
          userName: sampleUserName,
          marketApi: _marketApi,
        ),
      AppDestination.market => MarketScreen(api: _marketApi),
      AppDestination.forum => const ForumPage(),
      AppDestination.explore => const ExplorePage(),
      AppDestination.gardens => const GardensPage(),
      AppDestination.journal => const JournalPage(),
      AppDestination.care => const CarePage(),
    };
  }

  @override
  Widget build(BuildContext context) {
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
                height: 32,
                semanticLabel: 'UrFunFarming',
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: ProfileMenuButton(
                    userName: sampleUserName,
                    roles: widget.isGrower ? 'Grower and buyer' : 'Buyer',
                  ),
                ),
              ],
            ),
      body: NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: KeyedSubtree(key: ValueKey(_current), child: _page()),
        ),
      ),
      bottomNavigationBar: BottomBars(
        current: _current,
        onSelect: _select,
        showTools: widget.isGrower && _current.inHomeSection,
        hidden: _barHidden,
      ),
    );
  }
}
