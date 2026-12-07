// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/part_of_day.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';
import 'package:urfunfarming_mobile/widgets/sky_scene.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Figma: Home / Hero, the visitor's first card, on the sky for the time
/// of day.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.period,
    required this.onStartGrowing,
    required this.onBrowseMarket,
  });

  final PartOfDay period;
  final VoidCallback onStartGrowing;
  final VoidCallback onBrowseMarket;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
            Positioned.fill(child: SkyScene.hero(period: period)),
            // The buttons end 26 px above the skyline.
            Padding(
              padding: EdgeInsets.fromLTRB(
                21,
                25,
                21,
                SkyScene.skylineHeight(box.maxWidth) + 26,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Some of us grow.\nSome of us eat.\nMost of us do both.',
                      style: AppText.h1.copyWith(color: colors.onSurface),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Journal your plants, plan care around the forecast, '
                    'share the surplus.',
                    style: AppText.small.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      AppButton(
                        label: 'Start growing',
                        onPressed: onStartGrowing,
                        small: true,
                      ),
                      AppButton(
                        label: 'Browse market',
                        onPressed: onBrowseMarket,
                        style: AppButtonStyle.outline,
                        small: true,
                      ),
                    ],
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

/// A section title with an optional muted line under it and a "See all"
/// link beside it.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.onSeeAll,
    this.gapAbove = 0,
    this.gapBelow = 0,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  /// Space around the title. It is part of the heading so "See all" can
  /// take taps there too: the link looks small but is 44 px high or more.
  final double gapAbove;
  final double gapBelow;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final heading = Semantics(
      header: true,
      child: Text(title, style: AppText.h3.copyWith(color: colors.onSurface)),
    );
    final gaps = EdgeInsets.only(top: gapAbove, bottom: gapBelow);
    final linkStyle =
        Theme.of(context).textTheme.labelLarge!.merge(AppText.labelSmall);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onSeeAll case final onSeeAll?)
          Stack(
            // The link's pill reaches 4 px past the edge, as the text did.
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: gaps,
                child: Row(
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: 12),
                    // Keeps the link's room, so a long title wraps before it.
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: 0,
                        child: RichText(
                          text: TextSpan(text: 'See all', style: linkStyle),
                          textScaler: MediaQuery.textScalerOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: -4,
                child:
                    _SeeAll(onPressed: onSeeAll, gaps: gaps, style: linkStyle),
              ),
            ],
          )
        else
          Padding(padding: gaps, child: heading),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppText.small.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// "See all": taps anywhere in the heading's height, but the hover and
/// press highlight is a pill only as tall as the words.
class _SeeAll extends StatefulWidget {
  const _SeeAll({
    required this.onPressed,
    required this.gaps,
    required this.style,
  });

  final VoidCallback onPressed;
  final EdgeInsets gaps;
  final TextStyle style;

  @override
  State<_SeeAll> createState() => _SeeAllState();
}

class _SeeAllState extends State<_SeeAll> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return TextButton(
      onPressed: widget.onPressed,
      statesController: _states,
      style: TextButton.styleFrom(
        foregroundColor: color,
        textStyle: widget.style,
        minimumSize: Size.zero,
        // The label stays level with the title.
        padding: widget.gaps,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        // No full-height highlight or ripple; the pill below shows them.
        overlayColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
      child: ValueListenableBuilder<Set<WidgetState>>(
        valueListenable: _states,
        builder: (context, states, child) {
          // TextButton's own strengths: 8% on hover, 10% pressed or focused.
          final alpha = states.contains(WidgetState.pressed) ||
                  states.contains(WidgetState.focused)
              ? 26
              : states.contains(WidgetState.hovered)
                  ? 20
                  : 0;
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: color.withAlpha(alpha),
              shape: const StadiumBorder(),
            ),
            child: child,
          );
        },
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Text('See all'),
        ),
      ),
    );
  }
}

typedef _Step = ({
  String title,
  String text,
  String icon,
  Color color,
  String tool,
});

// Figma copy.
const List<_Step> _steps = [
  (
    title: 'Add your garden',
    text: 'Say what you planted and where: balcony, rooftop or a hydroponic '
        'rack.',
    icon: 'assets/icons/tile_gardens.svg',
    color: AppColors.gardens,
    tool: 'My gardens',
  ),
  (
    title: 'Log how it grows',
    text: 'Dated notes and photos for each plant. Keep them private or share '
        'them.',
    icon: 'assets/icons/tile_journal.svg',
    color: AppColors.journal,
    tool: 'Plant journal',
  ),
  (
    title: 'Follow the care plan',
    text: 'Watering and feeding tasks, planned around the weather forecast.',
    icon: 'assets/icons/tile_care.svg',
    color: AppColors.care,
    tool: 'Plant care',
  ),
  (
    title: 'Share the harvest',
    text: 'Post what you can’t eat. Neighbors contact you to arrange pickup.',
    icon: 'assets/icons/tile_market.svg',
    color: AppColors.market,
    tool: 'Market',
  ),
];

/// The card a Home section shows when it has nothing to list.
class SectionMessage extends StatelessWidget {
  const SectionMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        text,
        style: AppText.small.copyWith(color: colors.onSurfaceVariant),
      ),
    );
  }
}

/// Figma: How it works. The steps only explain: the tools need a grower's
/// account, and Market has its own button above.
class HowItWorks extends StatelessWidget {
  const HowItWorks({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          title: 'How it works',
          subtitle: 'From your first plant to sharing the harvest.',
        ),
        const SizedBox(height: 10),
        Material(
          color: colors.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            // With the rows' own 9 px, Figma's 16/18 padding and border.
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _steps.length; i++)
                  _StepRow(step: _steps[i], last: i == _steps.length - 1),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Figma: Home / Step. A line joins the icons down the card.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});

  final _Step step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: step.color,
                    shape: BoxShape.circle,
                  ),
                  child: SvgIcon(step.icon, size: 22, color: colors.onSurface),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      key: const ValueKey('step line'),
                      width: 2,
                      color: colors.outlineVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                // The gap to the next step sits inside the row, so the
                // line runs on to the next icon.
                padding: EdgeInsets.only(top: 2, bottom: last ? 0 : 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: AppText.label.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.text,
                      style: AppText.caption.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.surface,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        step.tool,
                        style: AppText.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma: Join. Pick the roles, then sign up with them ticked.
class JoinCard extends StatefulWidget {
  const JoinCard({super.key, required this.onCreateAccount});

  final void Function({bool grower, bool buyer}) onCreateAccount;

  @override
  State<JoinCard> createState() => _JoinCardState();
}

class _JoinCardState extends State<JoinCard>
    with AutomaticKeepAliveClientMixin {
  // Figma ticks "I grow food" to start with.
  bool _grower = true;
  bool _buyer = false;

  // Keeps the ticks when the card scrolls out of the list and back.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Start with one role.\nAdd the other any time.',
              style: AppText.h2.copyWith(color: AppColors.surface),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick one or both. You can change it later in your profile.',
            style: AppText.small.copyWith(color: AppColors.border),
          ),
          const SizedBox(height: 14),
          RoleCard(
            title: 'I grow food',
            description: 'Track your gardens, keep a plant journal, get care '
                'tasks and list your harvest.',
            selected: _grower,
            onChanged: (value) => setState(() => _grower = value),
          ),
          const SizedBox(height: 10),
          RoleCard(
            title: 'I buy local produce',
            description: 'Browse harvests near you and contact the grower to '
                'arrange pickup.',
            selected: _buyer,
            onChanged: (value) => setState(() => _buyer = value),
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Create account',
            expand: true,
            onPressed: () =>
                widget.onCreateAccount(grower: _grower, buyer: _buyer),
          ),
        ],
      ),
    );
  }
}
