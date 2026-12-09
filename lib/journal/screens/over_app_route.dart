// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';

/// Opens a journal form over the whole app, like the other modules'
/// forms, so the app bar and the bottom bar are hidden while it's open.
Future<T?> openOverApp<T>(BuildContext context, Widget page) {
  final journal = context.read<JournalProvider>();
  return Navigator.of(context, rootNavigator: true).push<T>(
    MaterialPageRoute<T>(
      // The root navigator is above the journal's provider, so pass it on.
      builder: (_) => ChangeNotifierProvider.value(
        value: journal,
        child: Scaffold(body: SafeArea(child: page)),
      ),
    ),
  );
}
