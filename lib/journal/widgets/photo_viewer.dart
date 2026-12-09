import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/format.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/theme.dart';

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
  return _open(
    context,
    PhotoViewer(
      photos: [for (final photo in entry.photos) NetworkImage(photo.src)],
      title: '$plantName · ${heightText(entry.heightCm)}',
      subtitle: '${longDate(entry.date)} · ${timeText(entry.time)} · '
          '${entry.stage.label}',
      heroTags: [
        for (var i = 0; i < entry.photos.length; i++) photoHeroTag(entry.id, i),
      ],
      start: start,
    ),
  );
}

/// Opens the photos of a form that isn't saved yet: links and photos
/// picked on the phone. No entry info yet, so only the "1 / 3" counter.
Future<void> showFormPhotos(
  BuildContext context, {
  required List<ImageProvider> photos,
  int start = 0,
}) {
  return _open(context, PhotoViewer(photos: photos, start: start));
}

Future<void> _open(BuildContext context, PhotoViewer viewer) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      // Tapping the dark green around the photo closes it.
      barrierDismissible: true,
      // Same dark green as the sheets and menus.
      barrierColor: AppColors.forest.withAlpha(115), // 45%
      barrierLabel: 'Close photos',
      pageBuilder: (_, __, ___) => viewer,
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// Figma: Plant journal · Photo viewer. Photos full width, with the
/// entry's info (when there is one) and "1 / 5" on a dark fade at the
/// bottom.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.photos,
    this.title,
    this.subtitle,
    this.heroTags,
    this.start = 0,
  });

  final List<ImageProvider> photos;

  /// "Cherry Tomato · 92 cm" and "24 Oct 2026 · 07.30 · Fruiting".
  final String? title;
  final String? subtitle;

  /// One per photo, the same as its tile's, so it flies from the tile.
  final List<String>? heroTags;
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
    final photos = widget.photos;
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
                                    image: photos[i],
                                    heroTag: widget.heroTags?[i],
                                    label: 'Photo ${i + 1}',
                                    onZoom: (zoomed) =>
                                        setState(() => _zoomed = zoomed),
                                    onTapOutside: () =>
                                        Navigator.of(context).pop(),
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
    final title = widget.title;
    final subtitle = widget.subtitle;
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
                    if (title != null)
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xCCFFFFFF), // white at 80%
                        ),
                      ),
                    ],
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

/// One photo, from a link or picked on the phone. While it loads: Figma's
/// camera and "Photo n". One that fails shows the broken photo card
/// instead of crashing. Pinch with two fingers to zoom, double tap to go
/// back to normal.
class _Photo extends StatefulWidget {
  const _Photo({
    required this.image,
    required this.heroTag,
    required this.label,
    required this.onZoom,
    required this.onTapOutside,
  });

  final ImageProvider image;

  /// Null when there is no tile to fly from.
  final String? heroTag;
  final String label;

  /// Tells the viewer when the photo is zoomed in or back to normal.
  final ValueChanged<bool> onZoom;

  /// A tap in the empty space around the picture, like the dark area.
  final VoidCallback onTapOutside;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  final _zoom = TransformationController();

  // Same tag as the tile, so the photo grows out of it when it opens and
  // shrinks back when it closes.
  Widget _hero(Widget child) {
    final tag = widget.heroTag;
    return tag == null ? child : Hero(tag: tag, child: child);
  }

  var _zoomed = false;

  // The picture's own width and height, known once it has loaded.
  ImageStream? _stream;
  Size? _pictureSize;
  late final _gotPicture = ImageStreamListener((info, _) {
    _pictureSize = Size(
      info.image.width.toDouble(),
      info.image.height.toDouble(),
    );
  });

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_checkZoom);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream?.removeListener(_gotPicture);
    _stream = widget.image.resolve(createLocalImageConfiguration(context))
      ..addListener(_gotPicture);
  }

  @override
  void dispose() {
    _stream?.removeListener(_gotPicture);
    _zoom.dispose();
    super.dispose();
  }

  // A tall photo fills the box from top to bottom, a wide one leaves
  // empty space above and below it. Only a tap in that empty space
  // closes the viewer, a tap on the picture itself doesn't.
  void _tapped(TapUpDetails details) {
    final picture = _pictureSize;
    final box = context.size;
    // Still loading or broken: the whole box counts as the photo.
    if (picture == null || box == null) return;
    // Same "contain" fit as the Image, in the middle of the box.
    final fitted = applyBoxFit(BoxFit.contain, picture, box).destination;
    final shown = Alignment.center.inscribe(fitted, Offset.zero & box);
    // When zoomed in, find the spot on the unzoomed photo first.
    final spot = _zoom.toScene(details.localPosition);
    if (!shown.contains(spot)) widget.onTapOutside();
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
      onTapUp: _tapped,
      onDoubleTap: _zoomed ? () => _zoom.value = Matrix4.identity() : null,
      child: InteractiveViewer(
        transformationController: _zoom,
        minScale: 1,
        maxScale: 4,
        child: _hero(
          Semantics(
            image: true,
            label: widget.label,
            child: Image(
              image: widget.image,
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
