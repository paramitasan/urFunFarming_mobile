// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/login_sheet.dart';
import 'package:urfunfarming_mobile/gardens/gardens_navigation.dart';
import 'package:urfunfarming_mobile/gardens/screens/explore_gardens_page.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';

/// Explore tab. Shows public gardens to everyone, logged in or not.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final gate = context.dependOnInheritedWidgetOfExactType<LoginGate>();
    // Without a gate, the page shows its own "unavailable" message.
    if (gate == null) return const ExploreGardensPage();

    final navigation = GardensNavigation(
      api: GardensApi(gate.api),
      canCreate: false,
      market: gate.api,
      onSessionCheck: gate.onSessionChange,
    );
    return ExploreGardensPage(
      onOpenGarden: (garden) =>
          navigation.openGarden(context, garden, ownerView: false),
    );
  }
}
