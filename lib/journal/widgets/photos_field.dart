import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_slot.dart';
import 'package:urfunfarming_mobile/theme.dart';

// Figma: upload/border, the dashed green of the photo boxes.
const _dashed = Color(0xFF6A9B7F);

// Figma: the message when a pasted link does not load.
const brokenLink = "Couldn't load this image. Try a different link "
    "(Google Drive links usually don't work).";

/// Figma: Photos. The photos of an entry, added by link for now. With no
/// photos it shows the "Add photos" box, after that the photos as tiles.
class PhotosField extends StatefulWidget {
  const PhotosField({
    super.key,
    required this.links,
    required this.onAdd,
    required this.onRemove,
    this.error,
  });

  final List<String> links;
  final ValueChanged<String> onAdd;
  final ValueChanged<int> onRemove;

  /// A message about the photos from the server.
  final String? error;

  @override
  State<PhotosField> createState() => _PhotosFieldState();
}

class _PhotosFieldState extends State<PhotosField> {
  final _link = TextEditingController();
  String? _linkError;
  bool _checking = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  // Until uploads exist (they need a Django change first).
  void _chooseFiles() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Photo upload is coming soon.')),
    );
  }

  Future<void> _addLink() async {
    var error = photoLinkError(_link.text);
    if (widget.links.length >= maxPhotos) {
      error = 'You can add up to $maxPhotos photos.';
    }
    if (error != null) return setState(() => _linkError = error);

    // Load the picture once before adding it, so a broken link is caught
    // here and not after saving.
    final link = photoLink(_link.text);
    setState(() {
      _checking = true;
      _linkError = null;
    });
    final loads = await _imageLoads(link);
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (loads) {
        widget.onAdd(link);
        _link.clear();
      } else {
        _linkError = brokenLink;
      }
    });
  }

  // True when the link gives a picture Flutter can show.
  Future<bool> _imageLoads(String link) async {
    final done = Completer<bool>();
    final stream = NetworkImage(link).resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener(
      (image, sync) {
        if (!done.isCompleted) done.complete(true);
      },
      onError: (error, stack) {
        if (!done.isCompleted) done.complete(false);
      },
    );
    stream.addListener(listener);
    final loads = await done.future
        .timeout(const Duration(seconds: 15), onTimeout: () => false);
    stream.removeListener(listener);
    return loads;
  }

  @override
  Widget build(BuildContext context) {
    final links = widget.links;
    final error = widget.error;
    final linkError = _linkError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text.rich(
          TextSpan(
            text: 'Photos',
            children: [
              TextSpan(
                text: ' (optional)',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 1.5,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 10),
        if (links.isEmpty)
          _Dropzone(onChoose: _chooseFiles)
        else ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, link) in links.indexed)
                _PhotoTile(
                  src: link,
                  number: i + 1,
                  onRemove: () => widget.onRemove(i),
                ),
              if (links.length < maxPhotos) _AddTile(onTap: _chooseFiles),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Up to 5 photos, max 5 MB each.\nJPG, PNG or WEBP.',
            style: TextStyle(
              fontSize: 12,
              height: 18 / 12,
              color: AppColors.muted,
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(error, style: _errorStyle),
        ],
        const SizedBox(height: 16), // 10 gap + 6 on top of the link part
        const Text(
          'Or add a photo by link',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: 1.5,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: JournalTextField(
                controller: _link,
                hint: 'Paste image link',
                small: true,
                hasError: linkError != null,
                keyboardType: TextInputType.url,
                onSubmitted: (_) => _addLink(),
              ),
            ),
            const SizedBox(width: 8),
            _AddLinkButton(
              // Not in Figma: faded while the picture is being checked.
              onTap: _checking ? null : _addLink,
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Figma: the red message takes the hint's place.
        Text(
          linkError ?? 'If the photo doesn’t show up, try another link.',
          style: linkError != null
              ? _errorStyle
              : const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }

  static const _errorStyle =
      TextStyle(fontSize: 12, height: 1.5, color: AppColors.danger);
}

/// Figma: Dropzone. The dashed box shown before any photo is added.
class _Dropzone extends StatelessWidget {
  const _Dropzone({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedBox(radius: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          children: [
            SvgPicture.asset(
              'assets/icons/journal_camera_large.svg',
              width: 32,
              height: 32,
            ),
            const SizedBox(height: 10),
            const Text(
              'Add photos',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(height: 10),
            // Figma: Button, ghost, small.
            Material(
              color: AppColors.surface,
              shape: const StadiumBorder(
                side: BorderSide(color: AppColors.forest, width: 1.5),
              ),
              child: InkWell(
                onTap: onChoose,
                customBorder: const StadiumBorder(),
                child: const Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 17.5, vertical: 9.5),
                  child: Text(
                    'Choose files',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Up to 5 photos, max 5 MB each.\nJPG, PNG or WEBP.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// One added photo with the small red remove badge in its corner.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.src,
    required this.number,
    required this.onRemove,
  });

  final String src;
  final int number;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 71,
      height: 64,
      child: Stack(
        children: [
          PhotoSlot(src: src, label: 'Photo $number', width: 71, height: 64),
          Positioned(
            left: 46,
            top: 3,
            child: Semantics(
              button: true,
              label: 'Remove photo $number',
              child: InkResponse(
                onTap: onRemove,
                radius: 16,
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFF5CFCA)),
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/journal_trash_small.svg',
                    width: 12,
                    height: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figma: Add photo. The dashed "+ Add" tile after the photos.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: CustomPaint(
        painter: const _DashedBox(radius: AppRadii.sm),
        child: SizedBox(
          width: 71,
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                'assets/icons/journal_plus_small.svg',
                width: 16,
                height: 16,
              ),
              const SizedBox(height: 2),
              const Text(
                'Add',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma: Add link. A 44 px button with a + and "Add link".
class _AddLinkButton extends StatelessWidget {
  const _AddLinkButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadii.sm)),
      side: BorderSide(color: AppColors.field, width: 1.5),
    );
    return Opacity(
      opacity: onTap == null ? 0.55 : 1,
      child: Material(
        color: AppColors.surface,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15.5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/icons/journal_plus_small.svg',
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Add link',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A rounded box with a 1.5 px dashed green border and a white fill.
class _DashedBox extends CustomPainter {
  const _DashedBox({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(box, Paint()..color = AppColors.surface);
    final line = Paint()
      ..color = _dashed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // The border sits inside the box, like Figma's.
    final path = Path()..addRRect(box.deflate(0.75));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), line);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.radius != radius;
}
