// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_list_controls.dart';
import 'package:urfunfarming_mobile/marketplace/listing_detail.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/listing_card.dart';

/// The grower's public Marketplace catalog, opened from a garden.
class GrowerListingsPage extends StatefulWidget {
  const GrowerListingsPage(
      {super.key,
      required this.api,
      required this.grower,
      this.onSessionCheck});

  final MarketApi api;
  final GardenOwner grower;
  final VoidCallback? onSessionCheck;

  @override
  State<GrowerListingsPage> createState() => _GrowerListingsPageState();
}

class _GrowerListingsPageState extends State<GrowerListingsPage> {
  late Future<MarketPage> _listings;

  @override
  void initState() {
    super.initState();
    _listings = _fetch(1);
  }

  Future<MarketPage> _fetch(int page) async {
    try {
      return await widget.api
          .catalog(page: page, filters: {'grower': widget.grower.username});
    } finally {
      if (mounted) widget.onSessionCheck?.call();
    }
  }

  void _load(int page) {
    final next = _fetch(page);
    setState(() {
      _listings = next;
    });
  }

  Future<void> _open(Harvest listing) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ListingDetail(widget.api, listing.id)),
    );
    if (mounted) widget.onSessionCheck?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BackTopBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: FutureBuilder<MarketPage>(
              future: _listings,
              builder: (context, snapshot) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Semantics(
                    header: true,
                    child: Text('${widget.grower.displayName}’s listings',
                        style: AppText.h1),
                  ),
                  const SizedBox(height: 20),
                  ..._results(snapshot),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _results(AsyncSnapshot<MarketPage> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        Center(
            child: CircularProgressIndicator(
                semanticsLabel: 'Loading grower listings'))
      ];
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        GardensListMessage(
          title: 'Could not load listings',
          message:
              error is MarketFailure ? error.message : 'Try again in a moment.',
          action: AppButton(
              label: 'Retry',
              onPressed: () => _load(1),
              style: AppButtonStyle.outline),
        ),
      ];
    }
    final page = snapshot.requireData;
    if (page.listings.isEmpty) {
      return const [
        GardensListMessage(
          title: 'No public listings',
          message: 'This grower has no listings available right now.',
        ),
      ];
    }
    return [
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final listing in page.listings)
            ListingCard(listing: listing, onView: () => _open(listing)),
        ],
      ),
      if (page.pages > 1)
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            IconButton(
              tooltip: 'Previous page',
              onPressed: page.page > 1 ? () => _load(page.page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('Page ${page.page} of ${page.pages}'),
            IconButton(
              tooltip: 'Next page',
              onPressed:
                  page.page < page.pages ? () => _load(page.page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
    ];
  }
}
