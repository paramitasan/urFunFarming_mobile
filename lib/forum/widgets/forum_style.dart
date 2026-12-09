import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/theme.dart';

/// Colours picked from the Figma. Swap for theme.dart values when convenient.
class ForumColors {
  const ForumColors._();

  static const background = AppColors.background;
  static const card = AppColors.surface;
  static const ink = AppColors.forest;
  static const body = AppColors.muted;
  static const muted = AppColors.muted;
  static const accent = AppColors.primary;
  static const chip = AppColors.navActive;
  static const border = AppColors.border;
  static const fieldBorder = AppColors.field;
  static const avatar = AppColors.forest;
  static const danger = AppColors.danger;
}

/// "just now", "4 mins ago", "1 h ago", "2 days ago", "3 months ago".
String timeAgo(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} ${diff.inMinutes == 1 ? 'min' : 'mins'} ago';
  }
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  if (diff.inDays < 30) {
    return '${diff.inDays} ${diff.inDays == 1 ? 'day' : 'days'} ago';
  }
  final months = diff.inDays ~/ 30;
  if (months < 12) return '$months ${months == 1 ? 'month' : 'months'} ago';
  final years = diff.inDays ~/ 365;
  return '$years ${years == 1 ? 'year' : 'years'} ago';
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Text field and dropdown look: white box, green border, red when in error.
InputDecoration forumInputDecoration({String? hint, String? errorText}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: ForumColors.muted),
    errorText: errorText,
    errorStyle: const TextStyle(color: ForumColors.danger),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: border(ForumColors.border, 1.5),
    focusedBorder: border(ForumColors.ink, 1.5),
    errorBorder: border(ForumColors.danger, 1.5),
    focusedErrorBorder: border(ForumColors.danger, 1.5),
  );
}
