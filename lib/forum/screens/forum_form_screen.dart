import 'dart:io';

// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/forum/forms/forum_form_data.dart';
import 'package:urfunfarming_mobile/forum/forum_api.dart';
import 'package:urfunfarming_mobile/forum/models/forum.dart';
import 'package:urfunfarming_mobile/forum/models/forum_detail.dart';
import 'package:urfunfarming_mobile/forum/models/forum_topic.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_style.dart';
import 'package:urfunfarming_mobile/forum/widgets/forum_widgets.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';

/// Create a post, or edit [forum] when it is given. Pops with the saved
/// [ForumDetail], or null when cancelled.
class ForumFormScreen extends StatefulWidget {
  const ForumFormScreen(
      {super.key, required this.api, this.forum, this.topics});

  final ForumApi api;
  final Forum? forum;
  final List<ForumTopic>? topics;

  @override
  State<ForumFormScreen> createState() => _ForumFormScreenState();
}

class _ForumFormScreenState extends State<ForumFormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  String? _topic;
  File? _picked; // a photo chosen now
  bool _removeCurrent = false; // edit: drop the photo already on the post
  List<ForumTopic>? _topics;
  String? _topicsError;
  Map<String, String> _errors = {};
  bool _saving = false;

  bool get _editing => widget.forum != null;

  @override
  void initState() {
    super.initState();
    final forum = widget.forum;
    final start =
        forum == null ? ForumFormData() : ForumFormData.fromForum(forum);
    _title = TextEditingController(text: start.title);
    _description = TextEditingController(text: start.description);
    _topic = start.topic;
    _topics = widget.topics;
    if (_topics == null) _loadTopics();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadTopics() async {
    setState(() => _topicsError = null);
    try {
      final topics = await widget.api.topics();
      if (mounted) setState(() => _topics = topics);
    } on MarketFailure catch (e) {
      if (mounted) setState(() => _topicsError = e.message);
    }
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors = {..._errors}..remove(field));
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final file = File(picked.path);
    final problem = ForumFormData.validateImage(file);
    setState(() {
      if (problem != null) {
        _errors = {..._errors, 'image': problem};
      } else {
        _errors = {..._errors}..remove('image');
        _picked = file;
      }
    });
  }

  Future<void> _submit() async {
    final data = ForumFormData(
      title: _title.text,
      description: _description.text,
      topic: _topic,
      image: _picked,
      removeImage: _removeCurrent,
    );
    final problems = data.validate();
    if (problems.isNotEmpty) {
      setState(() => _errors = problems);
      return;
    }
    setState(() {
      _errors = {};
      _saving = true;
    });
    try {
      final forum = widget.forum;
      final saved = forum == null
          ? await widget.api.createForum(data)
          : await widget.api.updateForum(forum.id, data);
      if (mounted) Navigator.of(context).pop(saved);
    } on FormFailure catch (e) {
      if (!mounted) return;
      final fields = {
        for (final entry in e.fields.entries)
          if (entry.key != '__all__' && entry.value.isNotEmpty)
            entry.key: entry.value.first,
      };
      setState(() {
        _errors = fields;
        _saving = false;
      });
      if (fields.isEmpty) showSnack(context, e.message);
    } on MarketFailure catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ForumColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            BackLink('Back to forum', onTap: () => Navigator.of(context).pop()),
            const SizedBox(height: 16),
            Text(_editing ? 'Edit Post' : 'Create New Post',
                style: const TextStyle(
                    color: ForumColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 28)),
            const SizedBox(height: 4),
            const Text('Share your thoughts to the community',
                style: TextStyle(color: ForumColors.body, fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ForumColors.card,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: ForumColors.border),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Title'),
                    TextField(
                      controller: _title,
                      maxLength: ForumFormData.titleMaxLength,
                      buildCounter: (_,
                              {required currentLength,
                              required isFocused,
                              maxLength}) =>
                          null,
                      onChanged: (_) => _clearError('title'),
                      decoration: forumInputDecoration(
                          hint: 'Summary of your post',
                          errorText: _errors['title']),
                    ),
                    const SizedBox(height: 18),
                    _label('Description'),
                    TextField(
                      controller: _description,
                      minLines: 5,
                      maxLines: 8,
                      maxLength: ForumFormData.descriptionMaxLength,
                      onChanged: (_) => _clearError('description'),
                      buildCounter: (_,
                              {required currentLength,
                              required isFocused,
                              maxLength}) =>
                          Text('$currentLength / $maxLength',
                              style: const TextStyle(color: ForumColors.muted)),
                      decoration: forumInputDecoration(
                          hint: 'Your question or thoughts',
                          errorText: _errors['description']),
                    ),
                    const SizedBox(height: 18),
                    _label('Topic'),
                    _topicField(),
                    const SizedBox(height: 18),
                    _imageSection(),
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(
                          child: ForumButton('Cancel',
                              outlined: true,
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).pop())),
                      const SizedBox(width: 12),
                      Expanded(
                          child: ForumButton(
                              _editing ? 'Save changes' : 'Create post',
                              loading: _saving,
                              onPressed: _topics == null ? null : _submit)),
                    ]),
                  ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, {String? optional}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text.rich(TextSpan(children: [
          TextSpan(
              text: text,
              style: const TextStyle(
                  color: ForumColors.ink, fontWeight: FontWeight.w600)),
          if (optional != null)
            TextSpan(
                text: ' $optional',
                style: const TextStyle(color: ForumColors.body)),
        ])),
      );

  Widget _topicField() {
    if (_topicsError != null) {
      return Row(children: [
        Expanded(
            child: Text(_topicsError!,
                style: const TextStyle(color: ForumColors.danger))),
        TextButton(onPressed: _loadTopics, child: const Text('Retry')),
      ]);
    }
    final topics = _topics;
    if (topics == null) {
      return const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: LinearProgressIndicator());
    }
    return ForumDropdown<String>(
      items: {for (final t in topics) t.value: t.label},
      value: _topic,
      hint: 'Select the topic of your post',
      errorText: _errors['topic'],
      onChanged: (value) {
        _clearError('topic');
        setState(() => _topic = value);
      },
    );
  }

  Widget _imageSection() {
    final currentUrl = widget.forum?.image;
    final label = _editing ? 'Upload new image' : 'Upload an image';
    final Widget content;
    if (_picked != null) {
      content = _FileRow(
        thumb: Image.file(_picked!, fit: BoxFit.cover),
        name: _picked!.path.split(Platform.pathSeparator).last,
        onRemove: () => setState(() => _picked = null),
      );
    } else if (currentUrl != null && !_removeCurrent) {
      content = _FileRow(
        thumb: Image.network(currentUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.image_outlined, color: ForumColors.muted)),
        name: 'Current image',
        onRemove: () => setState(() => _removeCurrent = true),
      );
    } else {
      content =
          _UploadBox(onChoose: _pickImage, error: _errors['image'] != null);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label(label, optional: _editing ? null : '(optional)'),
      content,
      if (_errors['image'] != null)
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(_errors['image']!,
              style: const TextStyle(color: ForumColors.danger, fontSize: 12)),
        ),
    ]);
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow(
      {required this.thumb, required this.name, required this.onRemove});

  final Widget thumb;
  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ForumColors.border, width: 1.5),
        ),
        child: Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(width: 44, height: 32, child: thumb)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ForumColors.ink))),
          IconButton(
              tooltip: 'Remove image',
              onPressed: onRemove,
              icon: const Icon(Icons.close, size: 20, color: ForumColors.ink)),
        ]),
      );
}

class _UploadBox extends StatelessWidget {
  const _UploadBox({required this.onChoose, required this.error});

  final VoidCallback onChoose;
  final bool error;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedBorder(error ? ForumColors.danger : ForumColors.accent),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(children: [
            const Icon(Icons.photo_camera_outlined,
                size: 30, color: ForumColors.accent),
            const SizedBox(height: 12),
            ForumButton('Choose a file',
                outlined: true, expand: false, onPressed: onChoose),
            const SizedBox(height: 12),
            const Text('JPG, JPEG, PNG, or WEBP, up to 5MB',
                style: TextStyle(color: ForumColors.body, fontSize: 13)),
          ]),
        ),
      );
}

class _DashedBorder extends CustomPainter {
  _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(16)));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorder old) => old.color != color;
}
