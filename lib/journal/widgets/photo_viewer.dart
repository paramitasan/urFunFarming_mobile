import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/models.dart';

// Figma: Scrim, #0C1C14 at 92%, over the whole app.
const _scrim = Color(0xEB0C1C14);

/// The Hero tag of photo [index] of entry [entryId]. The entry id keeps two
/// entries with a "photo 1" from sharing a tag.
String photoHeroTag(int entryId, int index) => 'journal-photo-$entryId-$index';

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
  var _zoomed = false;
  var _fingers = 0;

  // Zoomed in, or two fingers down for a pinch: dragging moves inside the
  // photo, so the pages and swipe down stop listening.
  bool get _locked => _zoomed || _fingers > 1;

  void _swipedDown(DragEndDetails details) {
    if ((details.primaryVelocity ?? 0) > 300) Navigator.of(context).pop();
  }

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
                        child: Listener(
                          onPointerDown: (_) => setState(() => _fingers++),
                          onPointerUp: (_) => setState(() => _fingers--),
                          onPointerCancel: (_) => setState(() => _fingers--),
                          child: GestureDetector(
                            onVerticalDragEnd: _locked ? null : _swipedDown,
                            child: Stack(
                              children: [
                                PageView.builder(
                                  controller: _pages,
                                  physics: _locked
                                      ? const NeverScrollableScrollPhysics()
                                      : null,
                                  itemCount: photos.length,
                                  onPageChanged: (i) =>
                                      setState(() => _index = i),
                                  itemBuilder: (_, i) => _Photo(
                                    src: photos[i].src,
                                    heroTag: photoHeroTag(widget.entry.id, i),
                                    label: 'Photo ${i + 1}',
                                    onZoom: (zoomed) =>
                                        setState(() => _zoomed = zoomed),
                                  ),
                                ),
                                _caption(photos.length),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _fadeWhenZoomed(
                        Column(
                          children: [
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

  /// Figma: the info hides while zoomed in, so the whole photo shows.
  Widget _fadeWhenZoomed(Widget child) {
    return AnimatedOpacity(
      opacity: _zoomed ? 0 : 1,
      duration: const Duration(milliseconds: 200),
      child: child,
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
      child: _fadeWhenZoomed(IgnorePointer(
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
      )),
    );
  }
}

/// One photo from its link. While it loads: Figma's camera and "Photo n".
/// A link that fails shows the broken photo card instead of crashing.
/// Pinch with two fingers to zoom, double tap to go back to normal.
class _Photo extends StatefulWidget {
  const _Photo({
    required this.src,
    required this.heroTag,
    required this.label,
    required this.onZoom,
  });

  final String src;
  final String heroTag;
  final String label;

  /// Tells the viewer when the photo is zoomed in or back to normal.
  final ValueChanged<bool> onZoom;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  final _zoom = TransformationController();
  var _zoomed = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_checkZoom);
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _checkZoom() {
    // A little over 1 so a tiny pinch doesn't count as zoomed.
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoom(zoomed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: _zoomed ? () => _zoom.value = Matrix4.identity() : null,
      child: InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: 4,
        // Same tag as the tile, so the photo grows out of it when it
        // opens and shrinks back when it closes.
        child: Hero(
          tag: widget.heroTag,
          child: Semantics(
            image: true,
            label: widget.label,
            child: Image.network(
              widget.src,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _Placeholder(widget.label),
              errorBuilder: (context, error, stack) => const _Broken(),
            ),
          ),
        ),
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
