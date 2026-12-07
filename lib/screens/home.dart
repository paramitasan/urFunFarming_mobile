// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/home_tile.dart';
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

/// The Home tab: greeting card and tiles that open every module.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.isGrower,
    required this.onOpen,
    this.userName = 'Muhamad Idris',
    this.today,
  });

  final bool isGrower;

  /// Called with the tile's destination; the shell switches to it.
  final ValueChanged<AppDestination> onOpen;

  // TODO: use the logged-in user's name once login exists.
  final String userName;

  /// Date and time for the card; defaults to now (injectable for tests).
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final now = today ?? DateTime.now();
    return ListView(
      // The bars float over the bottom of the list.
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _GreetingCard(
          period: PartOfDay.of(now),
          name: userName,
          meta: '${_formatDate(now)} · '
              '${isGrower ? 'Grower and buyer' : 'Buyer'}',
        ),
        if (isGrower)
          _TileSection(
            title: 'Growing tools',
            items: _growingTools,
            onOpen: onOpen,
          ),
        _TileSection(
          title: 'Around the neighborhood',
          items: _neighborhood,
          onOpen: onOpen,
        ),
      ],
    );
  }
}

/// Rows of three tiles, at least 136 px high, growing with the text.
class _TileSection extends StatelessWidget {
  const _TileSection({
    required this.title,
    required this.items,
    required this.onOpen,
  });

  final String title;
  final List<HomeTileItem> items;
  final ValueChanged<AppDestination> onOpen;

  static const _perRow = 3;
  static const _gap = 10.0;
  static const _minTileHeight = 136.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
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
