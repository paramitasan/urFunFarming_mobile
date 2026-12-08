// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/screens/journal_list_screen.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// Plant journal page, shown inside the app shell.
///
/// It owns the [JournalProvider] and a small Navigator of its own, so the
/// plant detail and the forms open inside the shell with the app bar and
/// bottom bars still showing, as in Figma.
class JournalPage extends StatefulWidget {
  const JournalPage({super.key, required this.api});

  /// The app's one MarketApi, for its session token.
  final MarketApi api;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => JournalProvider(JournalApi(widget.api))..loadList(),
      // Android back closes the journal's own pages first.
      child: NavigatorPopHandler(
        // Kept for Flutter 3.24.5, which has no onPopWithResult yet.
        // ignore: deprecated_member_use
        onPop: () => _navigator.currentState?.maybePop(),
        child: Navigator(
          key: _navigator,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => const JournalListScreen(),
          ),
        ),
      ),
    );
  }
}
