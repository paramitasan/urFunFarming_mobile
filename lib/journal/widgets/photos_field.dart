import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urfunfarming_mobile/journal/models.dart';
import 'package:urfunfarming_mobile/journal/validation.dart';
import 'package:urfunfarming_mobile/journal/widgets/entry_fields.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_slot.dart';
import 'package:urfunfarming_mobile/journal/widgets/photo_viewer.dart';
import 'package:urfunfarming_mobile/theme.dart';

// Figma: upload/border, the dashed green of the photo boxes.
const _dashed = Color(0xFF6A9B7F);

// Figma: the message when a pasted link does not load.
const brokenLink = "Couldn't load this image. Try a different link "
    "(Google Drive links usually don't work).";

/// Opens the phone's gallery (a file picker on Chrome) for up to [limit]
/// photos. Picked photos are made smaller first, so they stay under 5 MB.
Future<List<PhotoUpload>> pickFromGallery(int limit) async {
  final picker = ImagePicker();
  // pickMultiImage needs a limit of 2 or more, so one photo uses pickImage.
  final files = limit == 1
      ? [
          if (await picker.pickImage(
            source: ImageSource.gallery,
            maxWidth: 2048,
            imageQuality: 85,
          )
              case final file?)
            file,
        ]
      : await picker.pickMultiImage(
          limit: limit,
          maxWidth: 2048,
          imageQuality: 85,
        );
  return [
    for (final file in files)
      PhotoUpload(name: file.name, bytes: await file.readAsBytes()),
  ];
}

/// Figma: Photos. The entry's photos: links and photos picked on the
/// phone. With no photos it shows the "Add photos" box, after that the
/// photos as tiles. 5 photos at most, links and picked ones together.
class PhotosField extends StatefulWidget {
  const PhotosField({
    super.key,
    required this.links,
    required this.onAdd,
    required this.onRemove,
    required this.uploads,
    required this.onPick,
    required this.onRemoveUpload,
    this.pickPhotos = pickFromGallery,
    this.error,
  });

  final List<String> links;
  final ValueChanged<String> onAdd;
  final ValueChanged<int> onRemove;

  /// Photos picked on the phone, shown after the links.
  final List<PhotoUpload> uploads;
  final ValueChanged<List<PhotoUpload>> onPick;
  final ValueChanged<int> onRemoveUpload;

  /// Opens the gallery. Tests give a fake one.
  final Future<List<PhotoUpload>> Function(int limit) pickPhotos;

  /// A message about the photos from the server.
  final String? error;

  @override
  State<PhotosField> createState() => _PhotosFieldState();
}

class _PhotosFieldState extends State<PhotosField> {
  final _link = TextEditingController();
  String? _linkError;
  bool _checking = false;

  int get _count => widget.links.length + widget.uploads.length;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  // Opens the form's photos big, links first, then the picked ones,
  // the same order as the tiles.
  void _view(int start) {
    showFormPhotos(
      context,
      photos: [
        for (final link in widget.links) NetworkImage(link),
        for (final upload in widget.uploads) MemoryImage(upload.bytes),
      ],
      start: start,
    );
  }

  Future<void> _chooseFiles() async {
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) =>
        messenger.showSnackBar(SnackBar(content: Text(text)));
    final left = maxPhotos - _count;
    if (left <= 0) return say('You can add up to $maxPhotos photos.');

    final List<PhotoUpload> picked;
    try {
      picked = await widget.pickPhotos(left);
    } on Exception {
      return say("Couldn't open your photos. Try again.");
    }
    if (!mounted) return;
    // Same rules as the website. Some phones ignore the limit, so the
    // extra photos are left out too.
    final ok = picked.where(photoFileOk).toList();
    final fits = ok.take(left).toList();
    if (ok.length < picked.length) {
      say(photoFileProblem);
    } else if (fits.length < ok.length) {
      say('You can add up to $maxPhotos photos.');
    }
    if (fits.isNotEmpty) widget.onPick(fits);
  }

  Future<void> _addLink() async {
    var error = photoLinkError(_link.text);
    if (_count >= maxPhotos) {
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
    final uploads = widget.uploads;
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
        if (_count == 0)
          _Dropzone(onChoose: _chooseFiles)
        else ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, link) in links.indexed)
                _PhotoTile(
                  number: i + 1,
                  onView: () => _view(i),
                  onRemove: () => widget.onRemove(i),
                  photo: PhotoSlot(
                    src: link,
                    label: 'Photo ${i + 1}',
                    width: 71,
                    height: 64,
                  ),
                ),
              for (final (i, upload) in uploads.indexed)
                _PhotoTile(
                  number: links.length + i + 1,
                  onView: () => _view(links.length + i),
                  onRemove: () => widget.onRemoveUpload(i),
                  photo: Semantics(
                    image: true,
                    label: 'Photo ${links.length + i + 1}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        upload.bytes,
                        width: 71,
                        height: 64,
                        fit: BoxFit.cover,
                        // A file Flutter can't show still gets a tile.
                        errorBuilder: (context, error, stack) =>
                            const ColoredBox(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
              if (_count < maxPhotos) _AddTile(onTap: _chooseFiles),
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

/// One added photo (a link or a picked file) with the small red remove
/// badge in its corner.
class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.number,
    required this.onView,
    required this.onRemove,
  });

  final Widget photo;
  final int number;
  final VoidCallback onView;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 71,
      height: 64,
      child: Stack(
        children: [
          // Tap the photo to see it big. Filling the tile keeps it 71x64
          // even when a photo can't be shown. The remove badge is on top,
          // so it keeps its own tap.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onView,
              child: photo,
            ),
          ),
          Positioned(
            left: 46,
            top: 3,
            child: Semantics(
              button: true,
              label: 'Remove photo $number',
              // The white circle is the Material, so the tap shade shows
              // on it, like the other buttons.
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(
                  side: BorderSide(color: Color(0xFFF5CFCA)),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkResponse(
                  onTap: onRemove,
                  radius: 16,
                  child: SizedBox.square(
                    dimension: 22,
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/icons/journal_trash_small.svg',
                        width: 12,
                        height: 12,
                      ),
                    ),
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
    // The white fill is the Material and the dashes are drawn on top, so
    // the tap shade shows in between.
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: CustomPaint(
          foregroundPainter: const _DashedBox(radius: AppRadii.sm, fill: false),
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
  const _DashedBox({required this.radius, this.fill = true});

  final double radius;

  /// False for only the dashes, when a Material gives the white.
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    if (fill) canvas.drawRRect(box, Paint()..color = AppColors.surface);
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
  bool shouldRepaint(_DashedBox old) =>
      old.radius != radius || old.fill != fill;
}
