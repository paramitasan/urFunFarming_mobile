// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Figma "urFunFarming Tokens" (same values as the web :root colours).
class AppColors {
  const AppColors._();

  static const primary = Color(0xFF21C37E); // brand/primary
  static const forest = Color(0xFF125133); // brand/secondary, text/primary
  static const amber = Color(0xFFEA9E26); // brand/accent
  static const background = Color(0xFFE6F0DC); // surface/background
  static const surface = Color(0xFFFBFDFB); // surface/card
  static const muted = Color(0xFF386C5F); // text/secondary
  static const onPrimary = Color(0xFF0B2E1D); // text/on-primary
  static const border = Color(0xFFD9EDDF); // border/subtle
  static const field = Color(0xFFC9DFCB); // border/field, dashed chips
  static const danger = Color(0xFFB5452F); // status/error

  static const navActive = Color(0xFFD9EDDF); // navbar/item-active-bg
  static const navPressed = Color(0xFFEEF5E8); // navbar/item-hover-bg

  // tile/*
  static const gardens = Color(0xFFD9EDDF);
  static const journal = Color(0xFFFBEFD9);
  static const care = Color(0xFFDCEDF5);
  static const market = Color(0xFFFBE4D4);
  static const forum = Color(0xFFE8E2F6);
  static const explore = Color(0xFFFBF0BF);

  // sky/*
  static const skyDawn = Color(0xFFFBEFD9);
  static const skyDusk = Color(0xFFF3CFA6);
  static const sunEvening = Color(0xFFE8822A);
  static const skyNight = Color(0xFFC7CDE4);
  static const skyNightHaze = Color(0xFFD9E1E2);
  static const moon = Color(0xFFFBF5E2);
  static const moonRing = Color(0xFFE9DDB4);
  static const star = Color(0xFFFFFFFF);
  static const windowLit = Color(0xFFF4B84C);
  static const windowDim = Color(0xFFDEE3EE);
}

class AppRadii {
  const AppRadii._();

  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const pill = 999.0;
}

class AppNavbar {
  const AppNavbar._();

  static const height = 64.0;
  static const pillHeight = 50.0;
  static const pillPaddingX = 18.0;
  static const pillPaddingY = 6.0;
  static const inset = (height - pillHeight) / 2;

  // The grower tools bar is slimmer, with each icon beside its label.
  static const toolsHeight = 46.0;
  static const toolsPillHeight = 36.0;
  static const toolsPillPaddingX = 7.0;
  static const toolsInset = (toolsHeight - toolsPillHeight) / 2;

  // The page shows a little through both bars, a bit more through the
  // grower tools.
  static const backgroundAlpha = 217; // 85%
  static const toolsBackgroundAlpha = 191; // 75%
}

/// Figma text styles. Add the colour with copyWith.
class AppText {
  const AppText._();

  static const h1 = TextStyle(
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.56, // -2%
  );
  static const h2 = TextStyle(
    fontSize: 22,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.33, // -1.5%
  );
  static const h3 = TextStyle(
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.6,
    fontWeight: FontWeight.w400,
  );
  static const small = TextStyle(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );
  static const navLabelActive = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
  );
  static const navLabelInactive = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );
  static const button = TextStyle(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );

  static const label = TextStyle(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w600,
  );

  static const labelSmall = TextStyle(
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w600,
  );

  static const caption = TextStyle(
    fontSize: 12.5,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  static const menuItem = TextStyle(
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w500,
  );
}

class AppShadows {
  const AppShadows._();

  static const navbar = [
    BoxShadow(
      color: Color(0x14125133), // 8%
      offset: Offset(0, 8),
      blurRadius: 12,
    ),
  ];

  static const raised = [
    BoxShadow(
      color: Color(0x24125133), // 14%
      offset: Offset(0, 10),
      blurRadius: 15,
    ),
  ];

  static const menu = [
    BoxShadow(
      color: Color(0x38125133), // 22%
      offset: Offset(0, 12),
      blurRadius: 32,
    ),
  ];
}

/// Card look for the app (white surface, md corners, thin border).
///
/// This replaces `ThemeData.cardTheme`: Flutter 3.24.5 only has `CardTheme`,
/// while newer Flutter's `cardTheme` only accepts `CardThemeData`, so no
/// spelling of `cardTheme` compiles on both. Cards read this extension with
/// `Theme.of(context).extension<AppCardStyle>()` instead.
@immutable
class AppCardStyle extends ThemeExtension<AppCardStyle> {
  const AppCardStyle({
    this.color = AppColors.surface,
    this.shape = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      side: BorderSide(color: AppColors.border),
    ),
  });

  final Color color;
  final ShapeBorder shape;

  @override
  AppCardStyle copyWith({Color? color, ShapeBorder? shape}) =>
      AppCardStyle(color: color ?? this.color, shape: shape ?? this.shape);

  @override
  AppCardStyle lerp(AppCardStyle? other, double t) {
    if (other == null) return this;
    return AppCardStyle(
      color: Color.lerp(color, other.color, t) ?? color,
      shape: ShapeBorder.lerp(shape, other.shape, t) ?? shape,
    );
  }
}

/// The single app theme. Screens read colours from
/// `Theme.of(context).colorScheme`:
/// - surface / onSurface: page background / main text
/// - surfaceContainerLowest: cards and the floating bars
/// - onSurfaceVariant: muted text
/// - outline: outlined buttons (Figma Button "Outline" stroke)
/// - outlineVariant: card, bar and field borders (border/subtle)
/// - primary / onPrimary: green buttons and their dark label
/// - secondary / onSecondary: dark green fills with light text
/// - secondaryContainer: pale active pill in the bars
/// - tertiary: amber accents
/// - error: danger actions such as "Log out"
ThemeData appTheme() {
  final colorScheme =
      ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.forest,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.navActive,
    onSecondaryContainer: AppColors.forest,
    tertiary: AppColors.amber,
    onTertiary: AppColors.onPrimary,
    surface: AppColors.background,
    onSurface: AppColors.forest,
    surfaceContainerLowest: AppColors.surface,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.forest,
    outlineVariant: AppColors.border,
    error: AppColors.danger,
    onError: AppColors.surface,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Poppins',
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      // Figma: the logo sits on the left, on iPhone and in Chrome on a Mac
      // too (Flutter centers it there by default).
      centerTitle: false,
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.forest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    extensions: const [AppCardStyle()],
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
