// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// The big title of a page with a smaller line under it, the same size as
/// on the Plant journal.
class PageHeading extends StatelessWidget {
  const PageHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
  });

  /// The space between the heading and what comes under it.
  static const gapBelow = 14.0;

  final String title;
  final String subtitle;

  /// A button on the right of the title. It moves under the title when
  /// there is no room for both.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: AppText.h1.copyWith(color: AppColors.forest),
              ),
            ),
            if (action != null) action,
          ],
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }
}
