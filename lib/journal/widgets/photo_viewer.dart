import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/models.dart';

// Figma: Scrim, #0C1C14 at 92%, over the whole app.
const _scrim = Color(0xEB0C1C14);

/// Opens the photos of [entry] full screen, starting at photo [start].
/// It goes over the app's bars too, like Figma.
Future<void> showPhotoViewer(
  BuildContext context, {
  required String plantName,
  required JournalEntry entry,
  int start = 0,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: _scrim,
      barrierLabel: 'Close photos',
      pageBuilder: (_, __, ___) =>
          PhotoViewer(plantName: plantName, entry: entry, start: start),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// Figma: Plant journal · Photo viewer. One entry's photos, full width,
/// with the entry's info and "1 / 5" on a dark fade at the bottom.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.plantName,
    required this.entry,
    this.start = 0,
  });

  final String plantName;
  final JournalEntry entry;
  final int start;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.entry.photos;
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: LayoutBuilder(
                builder: (context, box) {
                  // Figma: full width, 470 high on a 390 wide phone. On a
                  // short screen it gets smaller, leaving room for the
                  // dots and the hint.
                  final height = math.min(
                    box.maxWidth * 470 / 390,
                    box.maxHeight - 160,
                  );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: height,
                        child: Stack(
                          children: [
                            PageView.builder(
                              controller: _pages,
                              itemCount: photos.length,
                              onPageChanged: (i) => setState(() => _index = i),
                              itemBuilder: (_, i) => _Photo(
                                src: photos[i].src,
                                label: 'Photo ${i + 1}',
                              ),
                            ),
                            _caption(photos.length),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      _Dots(count: photos.length, current: _index),
                      const SizedBox(height: 16),
                      const Text(
                        'Swipe for more photos · swipe down to close',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0x8CFFFFFF), // white at 55%
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Positioned(
              left: 20,
              top: 12,
              child: _CloseButton(
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Figma: Caption fade, Caption and Counter, at the photo's bottom.
  Widget _caption(int count) {
    final entry = widget.entry;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      // The photo can still be swiped through the caption.
      child: IgnorePointer(
        child: Container(
          height: 150,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x000C1C14), Color(0xD90C1C14)], // 0 to 85%
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.plantName} · ${heightText(entry.heightCm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${longDate(entry.date)} · ${timeText(entry.time)} · '
                      '${entry.stage.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xCCFFFFFF), // white at 80%
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Figma: Counter, a see-through pill. 4 px higher than the
              // caption's last line.
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: const ShapeDecoration(
                    color: Color(0x33FFFFFF), // white at 20%
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    '${_index + 1} / $count',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One photo from its link. While it loads: Figma's camera and "Photo n".
/// A link that fails shows the broken photo card instead of crashing.
class _Photo extends StatelessWidget {
  const _Photo({required this.src, required this.label});

  final String src;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      child: Image.network(
        src,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _Placeholder(label),
        errorBuilder: (context, error, stack) => const _Broken(),
      ),
    );
  }
}

/// Figma: Photo, before the picture has arrived.
class _Placeholder extends StatelessWidget {
  const _Placeholder(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFD9EDDF),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            'assets/icons/journal_viewer_camera.svg',
            width: 56,
            height: 56,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF17714A),
            ),
          ),
        ],
      ),
    );
  }
}

/// The broken photo card from the timeline, full size.
class _Broken extends StatelessWidget {
  const _Broken();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFDF1EE),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset('assets/icons/journal_alert.svg', width: 32),
          const SizedBox(height: 8),
          const Text(
            "Couldn't load this image",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF8A2E1C),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma: Page dots. The current photo is a 20 px bar, the rest dots.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: i == current ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == current ? Colors.white : const Color(0x66FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Figma: Close. A 44 px see-through circle with a white X.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      excludeSemantics: true,
      child: Material(
        color: const Color(0x29FFFFFF), // white at 16%
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/journal_viewer_close.svg',
                width: 22,
                height: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
