// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/gardens/models/garden.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_card_layout.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_form_layout.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';

/// Creates a planting in [garden] or edits [planting]. Pops true after saving.
class PlantingFormPage extends StatefulWidget {
  const PlantingFormPage({
    super.key,
    required this.api,
    required this.garden,
    this.planting,
    this.onSessionCheck,
  });

  final GardensApi api;
  final Garden garden;
  final Planting? planting;
  final VoidCallback? onSessionCheck;

  @override
  State<PlantingFormPage> createState() => _PlantingFormPageState();
}

class _PlantingFormPageState extends State<PlantingFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _crop;
  late final TextEditingController _dateText;
  late final TextEditingController _method;
  late final TextEditingController _photoUrl;
  DateTime? _date;
  bool _removePhoto = false;
  bool _saving = false;
  Map<String, String> _errors = const {};
  String? _message;

  @override
  void initState() {
    super.initState();
    final planting = widget.planting;
    final date = planting?.plantingDate;
    _name = TextEditingController(text: planting?.name);
    _crop = TextEditingController(text: planting?.crop);
    _date = date;
    _dateText = TextEditingController(
        text: date == null ? null : gardenDateLabel(date));
    _method = TextEditingController(text: planting?.growingMethod);
    _photoUrl = TextEditingController(text: planting?.photoUrl);
  }

  @override
  void dispose() {
    for (final controller in [_name, _crop, _dateText, _method, _photoUrl]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = jakartaDate();
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      currentDate: today,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Planting date',
    );
    if (!mounted || selected == null) return;
    setState(() {
      _date = selected;
      _dateText.text = gardenDateLabel(selected);
      _errors = {..._errors}..remove('planting_date');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    final crop = _crop.text.trim();
    final date = _date;
    final method = _method.text.trim();
    final photoUrl = _photoUrl.text.trim();
    final validation = {
      'name': gardensFieldLengthError(name, 100,
          requiredMessage: 'Enter a plant name.'),
      'crop':
          gardensFieldLengthError(crop, 100, requiredMessage: 'Enter a crop.'),
      if (date == null) 'planting_date': 'Choose a planting date.',
      'growing_method': gardensFieldLengthError(method, 80),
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
    if (errors.isNotEmpty || date == null) return;

    try {
      final planting = widget.planting;
      await widget.api.savePlanting(
        gardenId: widget.garden.id,
        plantingId: planting?.id,
        name: name,
        crop: crop,
        plantingDate: date,
        growingMethod: method,
        photoUrl: _removePhoto || photoUrl == (planting?.photoUrl ?? '')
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
    final planting = widget.planting;
    final garden = widget.garden;
    final editing = planting != null;
    final savedPhoto = planting?.imageUrl?.isNotEmpty ?? false;
    return GardensFormLayout(
      backLabel: 'Back to ${garden.name}',
      title: editing ? 'Edit plant' : 'Add plant',
      subtitle: '${garden.name} · ${garden.growingMethod}',
      submitLabel: editing ? 'Save changes' : 'Add plant',
      saving: _saving,
      onSave: _save,
      errorMessage: _message,
      fields: [
        AppField(
          label: 'Plant name',
          controller: _name,
          helper: 'For example Pak choy or Cherry tomato.',
          error: _errors['name'],
          enabled: !_saving,
          textInputAction: TextInputAction.next,
        ),
        AppField(
          label: 'Crop',
          controller: _crop,
          helper: 'For example leafy greens, herbs or fruiting vegetables.',
          error: _errors['crop'],
          enabled: !_saving,
          textInputAction: TextInputAction.next,
        ),
        AppField(
          label: 'Planting date',
          controller: _dateText,
          hint: 'Select a date',
          error: _errors['planting_date'],
          enabled: !_saving,
          onTap: _pickDate,
        ),
        AppField(
          label: 'Growing method',
          controller: _method,
          helper: 'Leave blank to use the garden’s method.',
          error: _errors['growing_method'],
          enabled: !_saving,
          textInputAction: TextInputAction.next,
        ),
        AppField(
          label: 'Photo URL (optional)',
          controller: _photoUrl,
          error: _errors['photo_url'] ?? _errors['photo'],
          enabled: !_saving && !_removePhoto,
          keyboardType: TextInputType.url,
        ),
        if (savedPhoto)
          GardensFormCheckbox(
            label: 'Remove current photo',
            value: _removePhoto,
            onChanged: _saving
                ? null
                : (value) => setState(() => _removePhoto = value),
          ),
      ],
    );
  }
}
