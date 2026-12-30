// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/gardens/screens/explore_gardens_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/garden_detail_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/garden_form_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/grower_listings_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/planting_detail_page.dart';
import 'package:urfunfarming_mobile/gardens/screens/planting_form_page.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/journal/journal_api.dart';
import 'package:urfunfarming_mobile/journal/journal_provider.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/screens/plant_detail_screen.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';

class GardensNavigation {
  GardensNavigation({
    required this.api,
    required this.canCreate,
    this.market,
    this.onSessionCheck,
  });

  final GardensApi api;
  final bool canCreate;
  final MarketApi? market;
  final VoidCallback? onSessionCheck;
  final _pendingDeletes = <(String, int)>{};

  void openExplore(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => Scaffold(
          appBar: const BackTopBar(),
          body: ExploreGardensPage(
            api: api,
            onSessionCheck: onSessionCheck,
            onOpenGarden: (garden) =>
                openGarden(routeContext, garden, ownerView: false),
          ),
        ),
      ),
    );
  }

  Future<bool> openGarden(
    BuildContext context,
    Garden garden, {
    required bool ownerView,
    String? backLabel,
  }) async {
    final changes = <Future<bool>>[];

    Future<bool> remember(Future<bool> operation) {
      changes.add(operation);
      return operation;
    }

    final marketplace = market;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (routeContext) => GardenDetailPage(
          api: api,
          gardenId: garden.id,
          ownerView: ownerView,
          backLabel: backLabel,
          canAddPlanting: ownerView && canCreate,
          onSessionCheck: onSessionCheck,
          onAddPlanting: ownerView
              ? (garden) => remember(_editPlanting(routeContext, garden))
              : null,
          onEditPlanting: ownerView
              ? (planting) =>
                  remember(_editPlanting(routeContext, garden, planting))
              : null,
          onDeletePlanting: ownerView
              ? (planting) => remember(_deletePlanting(routeContext, planting))
              : null,
          onOpenPlanting: (planting) =>
              _openPlanting(routeContext, garden, planting, ownerView),
          onOpenGrowerListings: marketplace == null
              ? null
              : (grower) => _openListings(routeContext, marketplace, grower),
        ),
      ),
    );
    return (await Future.wait(changes)).any((saved) => saved);
  }

  Future<bool> editGarden(BuildContext context, [Garden? garden]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GardenFormPage(
            api: api, garden: garden, onSessionCheck: onSessionCheck),
      ),
    );
    return saved == true;
  }

  Future<bool> _editPlanting(BuildContext context, Garden garden,
      [Planting? planting]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PlantingFormPage(
          api: api,
          garden: garden,
          planting: planting,
          onSessionCheck: onSessionCheck,
        ),
      ),
    );
    return saved == true;
  }

  // Opens the plant's journal page. Read-only when it's not your garden.
  void _openPlanting(
    BuildContext context,
    Garden garden,
    Planting planting,
    bool ownerView,
  ) {
    final marketplace = market;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => marketplace == null
            ? PlantingDetailPage(
                api: api, planting: planting, onSessionCheck: onSessionCheck)
            : ChangeNotifierProvider(
                create: (_) => JournalProvider(JournalApi(marketplace)),
                child: Scaffold(
                  body: SafeArea(
                    child: PlantDetailScreen(
                      plant: JournalPlant(
                        id: planting.id,
                        name: planting.displayName,
                        gardenName: garden.name,
                        plantingDate: planting.plantingDate,
                        isPublic: planting.journalIsPublic,
                        entryCount: planting.journalEntryCount,
                      ),
                      readOnly: !ownerView,
                      // The garden is right under this page.
                      onGarden: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  void _openListings(
      BuildContext context, MarketApi market, GardenOwner grower) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => GrowerListingsPage(
            api: market, grower: grower, onSessionCheck: onSessionCheck),
      ),
    );
  }

  Future<bool> deleteGarden(BuildContext context, Garden garden) =>
      _confirmDelete(
        context,
        key: ('garden', garden.id),
        title: 'Delete ${garden.name}?',
        message:
            'This permanently removes the garden, its plants, and their journal entries and care tasks.',
        button: 'Delete garden',
        success: 'Garden deleted.',
        remove: () => api.deleteGarden(garden.id),
      );

  Future<bool> _deletePlanting(BuildContext context, Planting planting) =>
      _confirmDelete(
        context,
        key: ('planting', planting.id),
        title: 'Delete ${planting.displayName}?',
        message:
            'This permanently removes the plant and its journal entries and care tasks.',
        button: 'Delete plant',
        success: 'Plant deleted.',
        remove: () => api.deletePlanting(planting.gardenId, planting.id),
      );

  Future<bool> _confirmDelete(
    BuildContext context, {
    required (String, int) key,
    required String title,
    required String message,
    required String button,
    required String success,
    required Future<void> Function() remove,
  }) async {
    if (!_pendingDeletes.add(key)) return false;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            AppButton(
              label: 'Cancel',
              style: AppButtonStyle.outline,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            AppButton(
              label: button,
              style: AppButtonStyle.danger,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return false;

      try {
        await remove();
        if (context.mounted) _feedback(context, success);
        return true;
      } on MarketFailure catch (error) {
        if (context.mounted) _feedback(context, error.message);
        return false;
      } finally {
        onSessionCheck?.call();
      }
    } finally {
      _pendingDeletes.remove(key);
    }
  }

  void _feedback(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }
}
