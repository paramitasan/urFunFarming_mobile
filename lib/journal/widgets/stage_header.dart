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
/// edge all follow the stage of the newest entry.
class StageHeader extends StatelessWidget {
  const StageHeader({
    super.key,
    required this.stage,
    required this.name,
    required this.gardenName,
    required this.onBack,
    required this.onMenu,
    this.loading = false,
  });

  final Stage stage;
  final String name;
  final String gardenName;
  final VoidCallback onBack;

  /// Opens the journal menu. Not tappable while loading.
  final VoidCallback onMenu;

  /// Figma: Stage header (loading). White bars instead of the name and
  /// garden; the colour is already known from the list.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = stage.colors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: ColoredBox(
        color: colors.solid,
        child: Stack(
          children: [
            Positioned(right: -23, bottom: -29, child: _FadedIcon(stage)),
            Positioned.fill(
              child: CustomPaint(painter: _ProgressPainter(stage)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Figma pulls the name 6 px up under the 40 px top bar,
                  // so the bar takes 34 px and its buttons hang over.
                  SizedBox(
                    height: 34,
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      maxHeight: 40,
                      child: _topBar(),
                    ),
                  ),
                  loading ? const _NameLoading() : _nameAndGarden(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _TopButton(
          icon: 'assets/icons/journal_arrow_left.svg',
          label: 'Back',
          alignment: Alignment.centerLeft,
          onTap: onBack,
        ),
        Opacity(
          opacity: loading ? 0.5 : 1,
          child: _TopButton(
            icon: 'assets/icons/journal_dots.svg',
            label: 'Journal menu',
            alignment: Alignment.centerRight,
            onTap: loading ? null : onMenu,
          ),
        ),
      ],
    );
  }

  Widget _nameAndGarden() {
    final text = stage.colors.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.h1.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(
                color: Color(0x3B000000), // black at 23%
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Figma: Garden chip, white with the stage's text colour.
        Container(
          padding: const EdgeInsets.fromLTRB(10, 5, 9, 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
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
          ),
        ),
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
    required this.alignment,
    required this.onTap,
  });

  final String icon;
  final String label;
  final Alignment alignment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox.square(
          dimension: 40,
          child: Align(
            alignment: alignment,
            child: SvgPicture.asset(icon, width: 24, height: 24),
          ),
        ),
      ),
    );
  }
}

/// The white bars shown while the timeline loads.
class _NameLoading extends StatelessWidget {
  const _NameLoading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The name line is 32 px high; the bar sits in its middle.
        SizedBox(
          height: 32,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 190,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0x73FFFFFF), // white at 45%
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: 150,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xCCFFFFFF), // white at 80%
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

  final Stage stage;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.22,
      child: Transform.rotate(
        angle: -12 * math.pi / 180,
        child: SvgPicture.asset(
          'assets/icons/journal_faded_${stage.api}.svg',
          width: 144,
          height: 144,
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
