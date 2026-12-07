// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

/// Gives the pages below it what [requireLogin] needs. The shell puts one
/// around every tab page.
class LoginGate extends InheritedWidget {
  const LoginGate({
    super.key,
    required this.api,
    required this.onSessionChange,
    required super.child,
  });

  final MarketApi api;

  /// Tells the shell to read the session again.
  final VoidCallback onSessionChange;

  static LoginGate of(BuildContext context) {
    final gate = context.getInheritedWidgetOfExactType<LoginGate>();
    assert(gate != null, 'requireLogin needs a LoginGate above this page.');
    return gate!;
  }

  /// For a page pushed from a tab: wrap it, so it can ask for a log in too.
  Widget forward(Widget page) =>
      LoginGate(api: api, onSessionChange: onSessionChange, child: page);

  @override
  bool updateShouldNotify(LoginGate oldWidget) => api != oldWidget.api;
}

enum _Choice { logIn, createAccount }

/// True when the user is logged in. A visitor gets the login sheet first:
/// the answer is true once they logged in or created an account from it,
/// false when they keep browsing.
///
///     if (!await requireLogin(context, title: ..., message: ...)) return;
Future<bool> requireLogin(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final gate = LoginGate.of(context);
  if (gate.api.session != null) return true;
  final navigator = Navigator.of(context);
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    barrierColor: AppColors.forest.withAlpha(115), // 45%
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
    ),
    builder: (_) => LoginSheet(title: title, message: message),
  );
  if (choice == null) return false;
  await navigator.push(
    MaterialPageRoute<bool>(
      builder: (_) => switch (choice) {
        _Choice.logIn =>
          LoginPage(api: gate.api, onLoggedIn: gate.onSessionChange),
        _Choice.createAccount =>
          RegisterPage(api: gate.api, onLoggedIn: gate.onSessionChange),
      },
    ),
  );
  gate.onSessionChange();
  return gate.api.session != null;
}

/// Figma: Login sheet. Shown to a visitor who taps something that needs an
/// account.
class LoginSheet extends StatelessWidget {
  const LoginSheet({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      // With Keep browsing's 44 px tap area, Figma's 34 px below its label.
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 22.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: ShapeDecoration(
                color: colors.outlineVariant,
                shape: const StadiumBorder(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
              child: SvgIcon(
                'assets/icons/menu_profile.svg',
                size: 22,
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.h2.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Log in',
            onPressed: () => Navigator.of(context).pop(_Choice.logIn),
            expand: true,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Create account',
            onPressed: () => Navigator.of(context).pop(_Choice.createAccount),
            style: AppButtonStyle.outline,
            expand: true,
          ),
          const SizedBox(height: 2.5),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: colors.onSurface,
                minimumSize: const Size(44, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: Theme.of(context)
                    .textTheme
                    .labelLarge!
                    .merge(AppText.button),
              ),
              child: const Text('Keep browsing'),
            ),
          ),
        ],
      ),
    );
  }
}
