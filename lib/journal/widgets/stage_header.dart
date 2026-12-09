import 'dart:math' as math;
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Stage header. The coloured card on top of a plant's
/// timeline. The colour, the faded corner icon and the line around the
/// edge all follow the stage of the newest entry. With no entries yet
/// ([stage] is null) it is a grey dashed card instead.
class StageHeader extends StatelessWidget {
  const StageHeader({
    super.key,
    required this.stage,
    required this.name,
    required this.gardenName,
    this.onBack,
    this.onMenu,
    this.onGarden,
    this.loading = false,
    this.caption,
    this.byline,
  });

  /// Null when the plant has no entries yet.
  final Stage? stage;
  final String name;
  final String gardenName;

  /// Goes back. Needed when there is no [caption].
  final VoidCallback? onBack;

  /// Opens the journal menu. Not tappable while loading. Null hides it
  /// (not the owner).
  final VoidCallback? onMenu;

  /// Tapping the garden chip. Null makes it plain (the forms).
  final VoidCallback? onGarden;

  /// Figma: Stage header (loading). White bars instead of the name and
  /// garden; the colour is already known from the list.
  final bool loading;

  /// Figma: the form headers, e.g. "New entry for". A small line above
  /// the name instead of the back and menu buttons.
  final String? caption;

  /// Figma: the viewer's line above the name, "Grown by Idris · Started
  /// 12 Sep 2026".
  final String? byline;

  @override
  Widget build(BuildContext context) {
    final stage = this.stage;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: ColoredBox(
        color: stage?.colors.solid ?? Colors.transparent,
        child: Stack(
          children: [
            Positioned(right: -23, bottom: -29, child: _FadedIcon(stage)),
            Positioned.fill(
              child: CustomPaint(
                painter: stage == null
                    ? _DashedBorderPainter()
                    : _ProgressPainter(stage),
              ),
            ),
            Padding(
              // The grey card's 2 px border sits inside, on top of this.
              padding: stage == null
                  ? const EdgeInsets.fromLTRB(16, 10, 16, 18)
                  : const EdgeInsets.fromLTRB(14, 8, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (caption case final caption?) ...[
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                        color: _ink.withAlpha(230), // 90%
                      ),
                    ),
                    const SizedBox(height: 10),
                  ] else
                    // Figma pulls the name 6 px up under the 40 px top
                    // bar, so the bar takes 34 px and its buttons hang
                    // over.
                    SizedBox(
                      height: 34,
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: 40,
                        child: _topBar(),
                      ),
                    ),
                  loading
                      ? _NameLoading(grey: stage == null)
                      : _nameAndGarden(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// White on the coloured card, dark green on the grey one.
  Color get _ink => stage == null ? AppColors.forest : Colors.white;

  Widget _topBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _TopButton(
          icon: 'assets/icons/journal_arrow_left.svg',
          label: 'Back',
          color: _ink,
          alignment: Alignment.centerLeft,
          onTap: onBack,
        ),
        if (onMenu != null)
          Opacity(
            opacity: loading ? 0.5 : 1,
            child: _TopButton(
              icon: 'assets/icons/journal_dots.svg',
              label: 'Journal menu',
              color: _ink,
              alignment: Alignment.centerRight,
              onTap: loading ? null : onMenu,
            ),
          ),
      ],
    );
  }

  Widget _nameAndGarden() {
    final grey = stage == null;
    final text = stage?.colors.text ?? AppColors.forest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (byline case final byline?) ...[
          Text(
            byline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              // White at 90% on the coloured card, dark green on the grey.
              color: grey ? _ink : _ink.withAlpha(230),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.h1.copyWith(
            color: _ink,
            // Only the white name gets a shadow.
            shadows: grey
                ? null
                : const [
                    Shadow(
                      color: Color(0x3B000000), // black at 23%
                      offset: Offset(0, 1),
                      blurRadius: 2,
                    ),
                  ],
          ),
        ),
        const SizedBox(height: 10),
        // Figma: Garden chip, white with the stage's text colour. Ink
        // instead of Container, so the tap ripple shows on the white.
        Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              color: grey ? AppColors.surface : Colors.white,
              border: grey ? Border.all(color: AppColors.border) : null,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: InkWell(
              onTap: onGarden,
              customBorder: const StadiumBorder(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 5, 9, 5),
                child: _gardenRow(text),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gardenRow(Color text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _tinted('assets/icons/journal_chip_sprout.svg', 13.12, text),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            gardenName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: text,
            ),
          ),
        ),
        const SizedBox(width: 4),
        _tinted('assets/icons/journal_chip_chevron.svg', 11.48, text),
      ],
    );
  }

  Widget _tinted(String asset, double size, Color color) {
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// A 40 px tap area with a 24 px white icon on one side.
class _TopButton extends StatelessWidget {
  const _TopButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.alignment,
    required this.onTap,
  });

  final String icon;
  final String label;
  final Color color;
  final Alignment alignment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      // Its own see-through Material, so the tap shade shows on top of the
      // header's colour instead of under it.
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: SizedBox.square(
            dimension: 40,
            child: Align(
              alignment: alignment,
              child: SvgPicture.asset(
                icon,
                width: 24,
                height: 24,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white bars shown while the timeline loads.
class _NameLoading extends StatelessWidget {
  const _NameLoading({required this.grey});

  /// Light green bars on the grey card, see-through white on colour.
  final bool grey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 190,
          height: 28,
          decoration: BoxDecoration(
            // white at 45%
            color: grey ? AppColors.border : const Color(0x73FFFFFF),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: 150,
          height: 28,
          decoration: BoxDecoration(
            // white at 80%
            color: grey ? AppColors.border : const Color(0xCCFFFFFF),
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ],
    );
  }
}

/// The big white stage icon in the corner, tilted and see-through.
class _FadedIcon extends StatelessWidget {
  const _FadedIcon(this.stage);

  final Stage? stage;

  @override
  Widget build(BuildContext context) {
    final stage = this.stage;
    return Opacity(
      opacity: 0.22,
      child: Transform.rotate(
        angle: -12 * math.pi / 180,
        // With no entries: the seedling in green instead of white.
        child: SvgPicture.asset(
          'assets/icons/journal_faded_${stage?.api ?? 'seedling'}.svg',
          width: 144,
          height: 144,
          colorFilter: stage == null
              ? const ColorFilter.mode(Color(0xFF3F9F74), BlendMode.srcIn)
              : null,
        ),
      ),
    );
  }
}

/// The 4 px line around the edge: light for the whole way round, then the
/// stage colour over one fifth per stage, going down the left side first.
class _ProgressPainter extends CustomPainter {
  _ProgressPainter(this.stage);

  final Stage stage;

  static const _inset = 3.0;
  static const _radius = 17.0;

  @override
  void paint(Canvas canvas, Size size) {
    const l = _inset;
    const t = _inset;
    final r = size.width - _inset;
    final b = size.height - _inset;
    const corner = Radius.circular(_radius);
    // Starts at the top left and goes anticlockwise, like in Figma.
    final edge = Path()
      ..moveTo(l + _radius, t)
      ..arcToPoint(const Offset(l, t + _radius),
          radius: corner, clockwise: false)
      ..lineTo(l, b - _radius)
      ..arcToPoint(Offset(l + _radius, b), radius: corner, clockwise: false)
      ..lineTo(r - _radius, b)
      ..arcToPoint(Offset(r, b - _radius), radius: corner, clockwise: false)
      ..lineTo(r, t + _radius)
      ..arcToPoint(Offset(r - _radius, t), radius: corner, clockwise: false)
      ..close();

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    // The track: white at 30% over the stage colour.
    canvas.drawPath(edge, line..color = const Color(0x4DFFFFFF));

    final part = (stage.index + 1) / Stage.values.length;
    for (final metric in edge.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * part),
        line
          ..color = stage.colors.solid
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      oldDelegate.stage != stage;
}

/// The grey card's 2 px dashed border: 6 px dashes with 4 px gaps.
class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // The line is drawn along its middle, 1 px in from the edge.
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(AppRadii.lg - 1),
        ),
      );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = noEntriesBorder;
    for (final metric in edge.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 10) {
        canvas.drawPath(metric.extractPath(start, start + 6), line);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
