import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Photo slot. One entry photo loaded from its link. While it
/// loads it shows a camera and [label]; a link that fails shows
/// "Couldn't load this image".
class PhotoSlot extends StatelessWidget {
  const PhotoSlot({
    super.key,
    required this.src,
    required this.label,
    this.width = 88,
    this.height = 66,
  });

  final String src;

  /// e.g. "Photo 1", also read out by screen readers.
  final String label;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Figma: the small form tiles show only the icon, no text.
    final small = height < 80;
    return Semantics(
      image: true,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: width,
          height: height,
          child: Image.network(
            src,
            fit: BoxFit.cover,
            // Until the picture arrives: the camera placeholder.
            loadingBuilder: (context, child, progress) => progress == null
                ? _withBorder(child)
                : _Placeholder(label, small: small),
            errorBuilder: (context, error, stack) => _Broken(small: small),
          ),
        ),
      ),
    );
  }

  // The photo keeps the slot's thin border, like in Figma.
  Widget _withBorder(Widget photo) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.field),
        borderRadius: BorderRadius.circular(10),
      ),
      child: photo,
    );
  }
}

/// Figma: Photo slot, State=Default.
class _Placeholder extends StatelessWidget {
  const _Placeholder(this.label, {required this.small});

  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return _Box(
      fill: const Color(0x8CD9EDDF), // border colour at 55%
      border: AppColors.field,
      small: small,
      children: [
        SvgPicture.asset('assets/icons/journal_camera.svg', width: 22),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    );
  }
}

/// Figma: Photo slot, State=Broken.
class _Broken extends StatelessWidget {
  const _Broken({required this.small});

  final bool small;

  @override
  Widget build(BuildContext context) {
    return _Box(
      fill: const Color(0xFFFDF1EE),
      border: const Color(0xFFEDC3B9),
      small: small,
      children: [
        SvgPicture.asset('assets/icons/journal_alert.svg', width: 20),
        const Text(
          "Couldn't load\nthis image",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            height: 1.5,
            color: Color(0xFF8A2E1C),
          ),
        ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.fill,
    required this.border,
    required this.children,
    required this.small,
  });

  final Color fill;
  final Color border;

  /// The icon, then the text. Small boxes show only the icon.
  final List<Widget> children;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          children.first,
          if (!small) ...[const SizedBox(height: 6), children.last],
        ],
      ),
    );
  }
}
