import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/journal/journal_colors.dart';
import 'package:urfunfarming_mobile/theme.dart';

// Figma: field corners are 10 in the journal form.
const _radius = BorderRadius.all(Radius.circular(AppRadii.sm));

/// Figma: a form field's label, 13 semibold, with a red * when it is
/// required.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
        ],
      ),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: AppColors.forest,
      ),
    );
  }
}

/// A label, the field, then the red error and the grey helper under it.
/// Figma keeps 6 px between each of them, and shows both lines at once.
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.error,
    this.helper,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? error;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    final helper = this.helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label, required: required),
        const SizedBox(height: 6),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.danger,
            ),
          ),
        ],
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(
            helper,
            style: const TextStyle(
              fontSize: 12,
              height: 18 / 12,
              color: AppColors.muted,
            ),
          ),
        ],
      ],
    );
  }
}

/// Figma: Mobile / Picker field. A 48 px box with an icon and the value;
/// tapping it opens the phone's date or time picker, so no keyboard.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.icon,
    required this.value,
    required this.semanticLabel,
    required this.onTap,
    this.hasError = false,
  });

  final String icon;
  final String value;

  /// e.g. "Date", read out with the value.
  final String semanticLabel;
  final VoidCallback onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      value: value,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: hasError ? AppColors.danger : AppColors.field,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: SizedBox(
            height: 48,
            child: Padding(
              // Figma's 14 plus the 1 px border, which Material does not add.
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Row(
                children: [
                  SvgPicture.asset(icon, width: 18, height: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.forest,
                      ),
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

/// Figma: Dropdown (Form). A 48 px box with the chosen value and a
/// chevron; tapping it opens a menu under it. [onTap] gets the box's own
/// context, so the menu knows where to open.
class FormDropdown extends StatelessWidget {
  const FormDropdown({
    super.key,
    required this.value,
    required this.semanticLabel,
    required this.onTap,
    this.hasError = false,
  });

  final String value;

  /// e.g. "Plant", read out with the value.
  final String semanticLabel;
  final void Function(BuildContext box) onTap;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      value: value,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: hasError ? AppColors.danger : AppColors.field,
          ),
        ),
        child: InkWell(
          onTap: () => onTap(context),
          borderRadius: _radius,
          child: SizedBox(
            height: 48,
            child: Padding(
              // Figma's 14 plus the 1 px border, like the picker field.
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SvgPicture.asset(
                    'assets/icons/journal_dropdown.svg',
                    width: 18,
                    height: 18,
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

/// Figma: Date and time. The date picker on the left, the 112 px time
/// picker on the right, each with its label and error.
class DateTimeRow extends StatelessWidget {
  const DateTimeRow({
    super.key,
    required this.date,
    required this.time,
    required this.onPickDate,
    required this.onPickTime,
    this.dateError,
    this.timeError,
  });

  /// The values as shown, e.g. "Mon, 7 Dec 2026" and "20.51".
  final String date;
  final String time;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final String? dateError;
  final String? timeError;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: FieldBox(
            label: 'Date',
            required: true,
            error: dateError,
            child: PickerField(
              hasError: dateError != null,
              icon: 'assets/icons/journal_calendar.svg',
              value: date,
              semanticLabel: 'Date',
              onTap: onPickDate,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 112,
          child: FieldBox(
            label: 'Time',
            required: true,
            error: timeError,
            child: PickerField(
              hasError: timeError != null,
              icon: 'assets/icons/journal_time.svg',
              value: time,
              semanticLabel: 'Time',
              onTap: onPickTime,
            ),
          ),
        ),
      ],
    );
  }
}

/// Figma: Height. A number field with "cm" after it.
class HeightField extends StatelessWidget {
  const HeightField({
    super.key,
    required this.controller,
    this.error,
    this.helper,
  });

  final TextEditingController controller;
  final String? error;

  /// e.g. "Last time: 92 cm" on a new entry.
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return FieldBox(
      label: 'Height',
      required: true,
      error: error,
      helper: helper,
      child: JournalTextField(
        controller: controller,
        hint: '0',
        suffix: 'cm',
        hasError: error != null,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        // Only digits, dots and commas.
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
        ],
      ),
    );
  }
}

/// Figma: Text input (48 px, optional unit like "cm") and Textarea (at
/// least 140 px) of the journal form. Red border when [hasError].
class JournalTextField extends StatelessWidget {
  const JournalTextField({
    super.key,
    required this.controller,
    this.hint,
    this.suffix,
    this.hasError = false,
    this.multiline = false,
    this.small = false,
    this.keyboardType,
    this.inputFormatters,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hint;

  /// A unit after the text, e.g. "cm".
  final String? suffix;
  final bool hasError;
  final bool multiline;

  /// 44 px instead of 48, like the photo link field.
  final bool small;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    // Figma: one line is 15 Regular; the note uses a taller line (1.6).
    final lineHeight = multiline ? 1.6 : 1.5;
    // On Chrome and desktop Flutter makes fields 8 px shorter (compact
    // density). The standard one keeps Figma's 48 and 44 px everywhere,
    // so the field matches the buttons next to it.
    return Theme(
      data: Theme.of(context).copyWith(visualDensity: VisualDensity.standard),
      child: _field(lineHeight),
    );
  }

  Widget _field(double lineHeight) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: _radius,
          borderSide: BorderSide(color: color, width: width),
        );
    final normal = border(hasError ? AppColors.danger : AppColors.field);
    final suffix = this.suffix;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: multiline ? 140 : 0),
      child: TextField(
        controller: controller,
        keyboardType: multiline ? TextInputType.multiline : keyboardType,
        inputFormatters: inputFormatters,
        onSubmitted: onSubmitted,
        minLines: multiline ? 4 : 1,
        maxLines: multiline ? 8 : 1,
        style: TextStyle(
          fontSize: 15,
          height: lineHeight,
          color: AppColors.forest,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintMaxLines: 3,
          hintStyle: TextStyle(
            fontSize: 15,
            height: lineHeight,
            color: AppColors.muted,
          ),
          suffixIcon: suffix == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 8, right: 15),
                  child: Text(
                    suffix,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ),
          suffixIconConstraints: const BoxConstraints(),
          filled: true,
          fillColor: AppColors.surface,
          isDense: true,
          // Figma's 14 plus the 1 px border; the outline adds 4 more on
          // each side by itself, so 11 here.
          contentPadding: multiline
              ? const EdgeInsets.symmetric(horizontal: 11, vertical: 13)
              : EdgeInsets.symmetric(
                  horizontal: 11, vertical: small ? 10.5 : 12.5),
          border: normal,
          enabledBorder: normal,
          // Not in Figma: the group's fields go green while typing.
          focusedBorder: border(
            hasError ? AppColors.danger : AppColors.primary,
            1.5,
          ),
        ),
      ),
    );
  }
}

/// Figma: Mobile / Form error banner. Shown at the top of the form when
/// it can't be saved; the fields with problems also turn red.
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFFF8E3DE),
          borderRadius: _radius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(
              'assets/icons/journal_alert_banner.svg',
              width: 20,
              height: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF8F3523),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma: Back link. An arrow and "Back", 44 px high to tap easily.
class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.onTap, this.label = 'Back'});

  final VoidCallback onTap;

  /// e.g. "Back to journal" on the new journal form.
  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: SizedBox(
        height: 44,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/icons/journal_back.svg', width: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma: Form card. White, rounded, with 20 px between its parts.
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: cardBorder),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const SizedBox(height: 20),
            child,
          ],
        ],
      ),
    );
  }
}

/// "Fields marked * are required."
class RequiredNote extends StatelessWidget {
  const RequiredNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        text: 'Fields marked ',
        children: [
          TextSpan(text: '*', style: TextStyle(color: AppColors.danger)),
          TextSpan(text: ' are required.'),
        ],
      ),
      style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted),
    );
  }
}
