// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_form_layout.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';

/// Creates a garden or edits an existing one. Pops true after saving.
class GardenFormPage extends StatefulWidget {
  const GardenFormPage(
      {super.key, required this.api, this.garden, this.onSessionCheck});

  final GardensApi api;
  final Garden? garden;
  final VoidCallback? onSessionCheck;

  @override
  State<GardenFormPage> createState() => _GardenFormPageState();
}

class _GardenFormPageState extends State<GardenFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _method;
  late final TextEditingController _summary;
  late final TextEditingController _notes;
  late final TextEditingController _photoUrl;
  late bool _public;
  bool _removePhoto = false;
  bool _saving = false;
  Map<String, String> _errors = const {};
  String? _message;

  @override
  void initState() {
    super.initState();
    final garden = widget.garden;
    _name = TextEditingController(text: garden?.name);
    _location = TextEditingController(text: garden?.location);
    _method = TextEditingController(text: garden?.growingMethod);
    _summary = TextEditingController(text: garden?.publicSummary);
    _notes = TextEditingController(text: garden?.privateNotes);
    _photoUrl = TextEditingController(text: garden?.photoUrl);
    _public = garden?.isPublic ?? false;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _location,
      _method,
      _summary,
      _notes,
      _photoUrl
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final location = _location.text.trim();
    final method = _method.text.trim();
    final photoUrl = _photoUrl.text.trim();
    final validation = {
      'name': gardensFieldLengthError(name, 100,
          requiredMessage: 'Enter a garden name.'),
      'location': gardensFieldLengthError(location, 120,
          requiredMessage: 'Enter a location or growing area.'),
      'growing_method': gardensFieldLengthError(method, 80,
          requiredMessage: 'Enter a growing method.'),
      if (!_removePhoto) 'photo_url': gardensFieldLengthError(photoUrl, 500),
    };
    final errors = {
      for (final entry in validation.entries)
        if (entry.value != null) entry.key: entry.value!,
    };
    setState(() {
      _errors = errors;
      _message = errors.isEmpty ? null : 'Check the highlighted fields.';
      _saving = errors.isEmpty;
    });
    if (errors.isNotEmpty) return;

    try {
      final garden = widget.garden;
      await widget.api.saveGarden(
        gardenId: garden?.id,
        name: name,
        location: location,
        growingMethod: method,
        publicSummary: _summary.text.trim(),
        privateNotes: _notes.text.trim(),
        isPublic: _public,
        photoUrl: _removePhoto || photoUrl == (garden?.photoUrl ?? '')
            ? null
            : photoUrl,
        clearPhoto: _removePhoto,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on FormFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _errors = {
          for (final field in error.fields.entries)
            field.key: field.value.join(' '),
        };
        _message = error.message;
      });
    } on MarketFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
      });
      if (error.status == 401) widget.onSessionCheck?.call();
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.garden != null;
    return GardensFormLayout(
      backLabel: 'Back to My gardens',
      title: editing ? 'Edit garden' : 'Add garden',
      subtitle: 'Describe the place where you grow.',
      submitLabel: editing ? 'Save changes' : 'Create garden',
      saving: _saving,
      onSave: _save,
      errorMessage: _message,
      fields: _fields(),
    );
  }

  List<Widget> _fields() {
    final hasSavedPhoto = widget.garden?.imageUrl?.isNotEmpty ?? false;
    return [
      AppField(
        label: 'Garden name',
        controller: _name,
        error: _errors['name'],
        enabled: !_saving,
        textInputAction: TextInputAction.next,
      ),
      AppField(
        label: 'Location or growing area',
        controller: _location,
        helper:
            'Use a neighborhood or general area, not your full home address.',
        error: _errors['location'],
        enabled: !_saving,
        textInputAction: TextInputAction.next,
      ),
      AppField(
        label: 'Growing method',
        controller: _method,
        error: _errors['growing_method'],
        enabled: !_saving,
        textInputAction: TextInputAction.next,
      ),
      AppField(
        label: 'Public summary',
        controller: _summary,
        helper: 'Shown to visitors when this garden is public.',
        error: _errors['public_summary'],
        enabled: !_saving,
        multiline: true,
      ),
      AppField(
        label: 'Private notes',
        controller: _notes,
        helper: 'Visible only to you.',
        error: _errors['private_notes'],
        enabled: !_saving,
        multiline: true,
      ),
      AppField(
        label: 'Photo URL (optional)',
        controller: _photoUrl,
        error: _errors['photo_url'] ?? _errors['photo'],
        enabled: !_saving && !_removePhoto,
        keyboardType: TextInputType.url,
      ),
      if (hasSavedPhoto)
        GardensFormCheckbox(
          label: 'Remove current photo',
          value: _removePhoto,
          onChanged:
              _saving ? null : (value) => setState(() => _removePhoto = value),
        ),
      GardensFormCheckbox(
        label: 'Show this garden publicly',
        value: _public,
        onChanged: _saving ? null : (value) => setState(() => _public = value),
      ),
    ];
  }
}
