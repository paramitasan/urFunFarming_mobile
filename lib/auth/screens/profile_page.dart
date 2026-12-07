// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';

/// The logged-in user's profile, opened from the avatar menu. Loads what
/// GET /api/auth/me/ gives; the rest of the form starts empty.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.api});

  /// The app's shared MarketApi, which holds the session.
  final MarketApi api;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final _auth = AuthApi(widget.api);
  AuthUser? _user;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final user = await _auth.me();
      if (mounted) setState(() => _user = user);
    } on MarketFailure catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  void _viewPublicProfile() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(
        content: Text('Public profiles are not available yet.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final error = _loadError;
    return Scaffold(
      appBar: const BackTopBar(),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          40 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          const FormPageHeading(
            title: 'Your profile',
            subtitle: 'Choose how neighbors see you, and keep your account '
                'secure.',
          ),
          const SizedBox(height: 20),
          if (user != null)
            _SummaryCard(user: user, onViewPublic: _viewPublicProfile)
          else if (error != null) ...[
            AppAlert(error, error: true),
            const SizedBox(height: 14),
            AppButton(
              label: 'Try again',
              onPressed: _load,
              style: AppButtonStyle.outline,
              expand: true,
            ),
          ] else
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

/// Figma: Identity. Avatar, name, @username and role tags. Area and
/// "Member since" are left out: the API does not return them.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.user, required this.onViewPublic});

  final AuthUser user;
  final VoidCallback onViewPublic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(12),
              // Shrinks with large text so it stays inside the circle.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  initialsOf(user.displayName),
                  style: AppText.h2.copyWith(
                    letterSpacing: 0,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            user.displayName,
            textAlign: TextAlign.center,
            style: AppText.h2.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            '@${user.username}',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: colors.onSurfaceVariant),
          ),
          if (user.isGrower || user.isBuyer) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                if (user.isGrower) const _RoleTag('Grower'),
                if (user.isBuyer) const _RoleTag('Buyer'),
              ],
            ),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: 'View public profile',
            onPressed: onViewPublic,
            style: AppButtonStyle.outline,
            expand: true,
          ),
        ],
      ),
    );
  }
}

class _RoleTag extends StatelessWidget {
  const _RoleTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.secondaryContainer,
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          fontWeight: FontWeight.w600,
          color: colors.onSurface,
        ),
      ),
    );
  }
}
