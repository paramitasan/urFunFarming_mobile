// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Field (Default, Disabled, Error, Multiline). A label, the input,
/// and a helper line that turns red with [error].
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.multiline = false,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onTap,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;

  /// Replaces [helper] and draws the red border.
  final String? error;
  final bool enabled;
  final bool multiline;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  /// Makes the field a picker: no typing, a chevron, and this on tap.
  final VoidCallback? onTap;

  static const _small = TextStyle(fontSize: 12.5, height: 1.5);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final error = this.error;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: color, width: width),
        );
    final normal = error == null
        ? border(colors.outlineVariant, 1)
        : border(colors.error, 1.5);
    final note = error ?? helper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: AppText.labelSmall.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: multiline ? TextInputType.multiline : keyboardType,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
          readOnly: onTap != null,
          onTap: onTap,
          minLines: multiline ? 4 : 1,
          maxLines: multiline ? 6 : 1,
          style: AppText.small.copyWith(
            color: enabled ? colors.onSurface : colors.onSurfaceVariant,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.small.copyWith(color: colors.onSurfaceVariant),
            suffixIcon: onTap == null
                ? null
                : Icon(Icons.expand_more, color: colors.onSurfaceVariant),
            filled: true,
            fillColor:
                enabled ? colors.surfaceContainerLowest : AppColors.navPressed,
            isDense: true,
            // 48 high for one line, as in Figma.
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 13.5,
            ),
            border: normal,
            enabledBorder: normal,
            disabledBorder: border(colors.outlineVariant, 1),
            focusedBorder: error == null
                ? border(colors.primary, 1.5)
                : border(colors.error, 1.5),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: _small.copyWith(
              color: error == null ? colors.onSurfaceVariant : colors.error,
            ),
          ),
        ],
      ],
    );
  }
}
