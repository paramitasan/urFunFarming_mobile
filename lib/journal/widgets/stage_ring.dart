import 'dart:math' as math;
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Mobile / Stage ring. A 44 px circle in the stage colour with the
/// stage icon in the middle. The ring fills up one fifth per stage, and
/// the small badge at the bottom right shows the plant's health.
class StageRing extends StatelessWidget {
  const StageRing({super.key, required this.stage, required this.health});

  final Stage stage;
  final Health health;

  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    // The flowering icon is drawn a little bigger in Figma.
    final iconSize = stage == Stage.flowering ? 25.0 : 22.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        // The badge's white outline sits 2 px past the ring.
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(size),
            painter: _RingPainter(stage),
          ),
          SvgPicture.asset(
            'assets/icons/journal_stage_${stage.api}.svg',
            width: iconSize,
            height: iconSize,
          ),
          Positioned(left: 29, top: 29, child: HealthBadge(health)),
        ],
      ),
    );
  }
}

/// Figma: Mobile / Health badge. A 13 px dot in the health colour with a
/// 2 px white outline and a tiny check, "!" or warning sign.
class HealthBadge extends StatelessWidget {
  const HealthBadge(this.health, {super.key});

  final Health health;

  @override
  Widget build(BuildContext context) {
    final iconSize = health == Health.attention ? 11.0 : 9.0;
    return Container(
      width: 17,
      height: 17,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: health.colors.solid,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: SvgPicture.asset(
        'assets/icons/journal_badge_${health.api}.svg',
        width: iconSize,
        height: iconSize,
      ),
    );
  }
}

/// Figma: Stage ring (no entries). A grey dashed circle with a small
/// sprout, for a plant whose entries were all deleted.
class EmptyStageRing extends StatelessWidget {
  const EmptyStageRing({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRingPainter(),
      child: SizedBox.square(
        dimension: StageRing.size,
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/journal_sprout_small.svg',
            width: 20,
            height: 20,
          ),
        ),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      size.width / 2,
      Paint()..color = emptyRingFill,
    );

    // Flutter has no dashed lines, so we cut the circle into
    // 4 px dashes with 3 px gaps, like Figma.
    final circle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: size.width / 2 - 0.75));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = emptyRingDash;
    for (final metric in circle.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 7) {
        canvas.drawPath(metric.extractPath(start, start + 4), line);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter oldDelegate) => false;
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.stage);

  final Stage stage;

  // Track width in Figma: 3.52 px of the 44 px ring.
  static const _width = 3.52;
  static const _track = Color(0xFFE3ECE4);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    // The light stage colour inside.
    canvas.drawCircle(center, radius, Paint()..color = stage.colors.fill);

    // The ring is drawn along the middle of its width.
    final rect = Rect.fromCircle(center: center, radius: radius - _width / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    canvas.drawArc(rect, 0, 2 * math.pi, false, line..color = _track);

    // Seedling fills 1/5, vegetative 2/5 ... harvested the whole ring,
    // starting at the top and going clockwise.
    final part = (stage.index + 1) / Stage.values.length;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * part,
      false,
      line..color = stage.colors.solid,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.stage != stage;
}
