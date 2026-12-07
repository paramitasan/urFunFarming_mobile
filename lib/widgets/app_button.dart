// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

enum AppButtonStyle { primary, outline, danger, dangerOutline }

/// Figma: Button (Primary, Outline, Danger, Danger outline; Medium 48 or
/// Small 44 high).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.small = false,
    this.expand = false,
  });

  final String label;

  /// Null shows the button disabled, e.g. while a request runs.
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final bool small;

  /// Fills the width, as the form buttons do.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (fill, text, border) = switch (style) {
      AppButtonStyle.primary => (colors.primary, colors.onPrimary, null),
      AppButtonStyle.outline => (
          colors.surfaceContainerLowest,
          colors.onSurface,
          colors.outline,
        ),
      AppButtonStyle.danger => (colors.error, colors.onError, null),
      AppButtonStyle.dangerOutline => (
          colors.surfaceContainerLowest,
          colors.error,
          colors.error,
        ),
    };
    final buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 0, small ? 44 : 48),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: small ? 18 : 22),
      ),
      shape: WidgetStatePropertyAll(
        StadiumBorder(
          side: border == null
              ? BorderSide.none
              : BorderSide(color: border, width: 1.5),
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? fill.withAlpha(140) : fill,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? text.withAlpha(140) : text,
      ),
      elevation: const WidgetStatePropertyAll(0),
      // Merged so the label keeps the theme's Poppins.
      textStyle: WidgetStatePropertyAll(
        Theme.of(context).textTheme.labelLarge!.merge(AppText.button),
      ),
    );
    return TextButton(
      onPressed: onPressed,
      style: buttonStyle,
      // Centred when large text wraps it.
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}
