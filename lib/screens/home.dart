// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/listing_detail.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/screens/forum_preview.dart';
import 'package:urfunfarming_mobile/screens/home_profile_card.dart';
import 'package:urfunfarming_mobile/screens/home_visitor.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/home_tile.dart';
import 'package:urfunfarming_mobile/widgets/listing_card.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';

const _growingTools = [
  HomeTileItem(
    name: 'My gardens',
    description: 'Beds and plants',
    icon: 'assets/icons/tile_gardens.svg',
    color: AppColors.gardens,
    destination: AppDestination.gardens,
  ),
  HomeTileItem(
    name: 'Plant journal',
    description: 'Logs and photos',
    icon: 'assets/icons/tile_journal.svg',
    color: AppColors.journal,
    destination: AppDestination.journal,
  ),
  HomeTileItem(
    name: 'Plant care',
    description: 'This week’s tasks',
    icon: 'assets/icons/tile_care.svg',
    color: AppColors.care,
    destination: AppDestination.care,
  ),
];

const _neighborhood = [
  HomeTileItem(
    name: 'Market',
    description: 'Fresh harvests',
    icon: 'assets/icons/tile_market.svg',
    color: AppColors.market,
    destination: AppDestination.market,
  ),
  HomeTileItem(
    name: 'Forum',
    description: 'Ask growers',
    icon: 'assets/icons/tile_forum.svg',
    color: AppColors.forum,
    destination: AppDestination.forum,
  ),
  HomeTileItem(
    name: 'Explore gardens',
    description: 'Public gardens',
    icon: 'assets/icons/tile_explore.svg',
    color: AppColors.explore,
    destination: AppDestination.explore,
  ),
];

/// Opens the sign-up page with these roles ticked.
typedef CreateAccount = void Function({bool grower, bool buyer});

/// The Home tab: greeting card and tiles that open every module. A visitor
/// gets the landing page's hero instead of the greeting.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.isGrower,
    required this.onOpen,
    this.onCreateAccount,
    this.userName,
    this.roles = '',
    this.today,
    this.marketApi,
    this.onSessionCheck,
    this.user,
    this.onOpenProfile,
  });

  /// Shows the growing tools.
  final bool isGrower;

  /// Called with the tile's destination; the shell switches to it.
  final ValueChanged<AppDestination> onOpen;

  /// Called from the visitor's sign-up buttons.
  final CreateAccount? onCreateAccount;

  /// The logged-in user's name; null for a visitor, who gets the hero.
  final String? userName;

  /// e.g. "Grower and buyer", shown after the date when known.
  final String roles;

  /// Date and time for the card; defaults to now (injectable for tests).
  final DateTime? today;

  /// Loads the newest listings; without it the section is left out.
  final MarketApi? marketApi;

  /// Called when a load or a page opened from here may have changed the
  /// session, so the shell can catch up.
  final VoidCallback? onSessionCheck;

  /// The logged-in user, once loaded, for the profile card.
  final AuthUser? user;

  /// Opens the profile page, from the card's "+ Add" chips.
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    final visitor = userName == null;
    // Figma spaces the visitor's sections further apart.
    final gap = visitor ? 28.0 : 20.0;
    return ListView(
      // The bars float over the bottom of the list.
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (userName case final name?)
          _GreetingCard(
            period: PartOfDay.of(now),
            name: name,
            meta: roles.isEmpty
                ? _formatDate(now)
                : '${_formatDate(now)} · $roles',
          )
        else
          HomeHero(
            period: PartOfDay.of(now),
            onStartGrowing: () => onCreateAccount?.call(),
            onBrowseMarket: () => onOpen(AppDestination.market),
          ),
        if (isGrower)
          _TileSection(
            title: 'Growing tools',
            items: _growingTools,
            gap: gap,
            onOpen: onOpen,
          ),
        if (!visitor)
          _TileSection(
            title: 'Around the neighborhood',
            items: _neighborhood,
            gap: gap,
            onOpen: onOpen,
          ),
        // Logged in, the website shows who you are where visitors get
        // the newest listings.
        if (!visitor) ...[
          SizedBox(height: gap),
          HomeProfileCard(
            // A new user (after a profile save) loads the card again.
            key: ObjectKey(user),
            user: user ??
                AuthUser(
                  username: '',
                  displayName: userName!,
                  isGrower: isGrower,
                  isBuyer: false,
                ),
            api: marketApi,
            onOpenProfile: () => onOpenProfile?.call(),
            onSessionCheck: onSessionCheck,
          ),
        ],
        if (visitor) ...[
          SizedBox(height: gap),
          const HowItWorks(),
          if (marketApi case final api?)
            _FreshListings(
              api: api,
              gap: gap,
              onSeeAll: () => onOpen(AppDestination.market),
              onSessionCheck: onSessionCheck,
            ),
          if (marketApi case final api?)
            ForumPreview(
              api: api,
              gap: gap,
              onSeeAll: () => onOpen(AppDestination.forum),
            ),
          if (onCreateAccount case final onCreateAccount?) ...[
            SizedBox(height: gap),
            JoinCard(onCreateAccount: onCreateAccount),
          ],
        ],
      ],
    );
  }
}

/// Rows of three tiles, at least 136 px high, growing with the text.
class _TileSection extends StatelessWidget {
  const _TileSection({
    required this.title,
    required this.items,
    required this.gap,
    required this.onOpen,
  });

  final String title;
  final List<HomeTileItem> items;

  /// Space above the section.
  final double gap;
  final ValueChanged<AppDestination> onOpen;

  static const _perRow = 3;
  static const _gap = 10.0;
  static const _minTileHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.h3.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: _gap),
          for (var start = 0; start < items.length; start += _perRow) ...[
            if (start > 0) const SizedBox(height: _gap),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minTileHeight),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + _perRow; i++) ...[
                      if (i > start) const SizedBox(width: _gap),
                      Expanded(
                        child: i < items.length
                            ? HomeTile(
                                item: items[i],
                                onTap: () => onOpen(items[i].destination),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Figma: Fresh from nearby rooftops. Says so when there is nothing to show.
class _FreshListings extends StatefulWidget {
  const _FreshListings({
    required this.api,
    required this.gap,
    required this.onSeeAll,
    this.onSessionCheck,
  });

  final MarketApi api;
  final double gap;
  final VoidCallback onSeeAll;
  final VoidCallback? onSessionCheck;

  static const shown = 6;

  @override
  State<_FreshListings> createState() => _FreshListingsState();
}

class _FreshListingsState extends State<_FreshListings> {
  late final Future<MarketPage> _page;

  @override
  void initState() {
    super.initState();
    _page = widget.api.catalog();
    // An expired token is dropped during the load.
    _page.then((_) => _checkSession(), onError: (_) => _checkSession());
  }

  void _checkSession() {
    if (mounted) widget.onSessionCheck?.call();
  }

  // The listing page has its own sign-in.
  Future<void> _open(Harvest listing) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ListingDetail(widget.api, listing.id),
    ));
    _checkSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MarketPage>(
      future: _page,
      builder: (context, snapshot) {
        final List<Widget> cards;
        String? message;
        if (snapshot.connectionState != ConnectionState.done) {
          cards = const [
            ListingCardPlaceholder(),
            ListingCardPlaceholder(),
            ListingCardPlaceholder(),
          ];
        } else if (snapshot.data case final page?
            when page.listings.isNotEmpty) {
          cards = [
            for (final listing in page.listings.take(_FreshListings.shown))
              ListingCard(listing: listing, onView: () => _open(listing)),
          ];
        } else {
          cards = const [];
          message = snapshot.hasError
              ? 'Couldn’t load the listings. Try again later.'
              : 'No listings yet.';
        }
        return _ListingsSection(
          gap: widget.gap,
          onSeeAll: widget.onSeeAll,
          cards: cards,
          message: message,
        );
      },
    );
  }
}

class _ListingsSection extends StatelessWidget {
  const _ListingsSection({
    required this.gap,
    required this.onSeeAll,
    required this.cards,
    this.message,
  });

  final double gap;
  final VoidCallback onSeeAll;
  final List<Widget> cards;

  /// Shown instead of the cards.
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(
          title: 'Fresh from nearby rooftops',
          onSeeAll: onSeeAll,
          gapAbove: gap,
          gapBelow: 10,
        ),
        if (message case final message?)
          SectionMessage(message)
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    cards[i],
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Figma: Home / Greeting card, with the sky for the time of day.
class _GreetingCard extends StatelessWidget {
  const _GreetingCard({
    required this.period,
    required this.name,
    required this.meta,
  });

  final PartOfDay period;
  final String name;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headline = AppText.h2.copyWith(color: colors.onSurface);
    final radius = BorderRadius.circular(AppRadii.lg);
    return LayoutBuilder(
      builder: (context, box) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: SkyScene(period: period)),
            // The text ends 32 px into the skyline, above the buildings.
            Padding(
              padding: EdgeInsets.fromLTRB(
                21,
                19,
                89,
                SkyScene.skylineHeight(box.maxWidth) - 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(period.greeting, style: headline),
                  Text('$name.', style: headline),
                  const SizedBox(height: 8),
                  Text(
                    meta,
                    style: AppText.caption.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Fri, 20 Nov", as in the design.
String _formatDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
