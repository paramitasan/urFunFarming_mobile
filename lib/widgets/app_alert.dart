// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Figma: Alert (Tone Success / Error).
class AppAlert extends StatelessWidget {
  const AppAlert(this.message, {super.key, this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      // Read out as soon as it appears.
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:
              error ? colors.surfaceContainerLowest : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: error ? Border.all(color: colors.error) : null,
        ),
        child: Text(
          message,
          style: AppText.small.copyWith(
            color: error ? colors.error : colors.onSurface,
          ),
        ),
      ),
    );
  }
}
