// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';
import 'package:urfunfarming_mobile/widgets/profile_menu.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';
import 'package:urfunfarming_mobile/widgets/svg_icon.dart';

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
  final _scroll = ScrollController();
  AuthUser? _user;
  String? _loadError;

  // The form. Only the name and roles come from the server; the API has
  // no bio, area, city, phone or email yet, so those start empty.
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _area = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _grower = false;
  bool _buyer = false;
  bool _saving = false;
  Map<String, String> _errors = {};

  // The alert above the summary card, after Save.
  ({String message, bool error})? _alert;

  // The website's wording (accounts/forms.py and Django's EmailValidator).
  static const _roleError = 'Pick at least one role: growing, buying, or both.';
  static const _emailError = 'Enter a valid email address.';
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _displayName,
      _username,
      _bio,
      _area,
      _city,
      _phone,
      _email,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final user = await _auth.me();
      if (!mounted) return;
      setState(() {
        _user = user;
        _reset(user);
      });
    } on MarketFailure catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  // Back to what was loaded, as the website's Cancel link does.
  void _reset(AuthUser user) {
    _displayName.text = user.displayName;
    _username.text = user.username;
    for (final c in [_bio, _area, _city, _phone, _email]) {
      c.clear();
    }
    _grower = user.isGrower;
    _buyer = user.isBuyer;
    _errors = {};
    _alert = null;
  }

  void _cancel() {
    final user = _user;
    if (user == null || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _reset(user));
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final errors = {
      if (!_grower && !_buyer) 'roles': _roleError,
      if (email.isNotEmpty && !_emailPattern.hasMatch(email))
        'email': _emailError,
    };
    if (errors.isNotEmpty) {
      _showAlert('Some fields need another look.', error: true, errors: errors);
      return;
    }
    setState(() {
      _errors = {};
      _saving = true;
    });
    try {
      await _auth.saveProfile(
        displayName: _displayName.text.trim(),
        bio: _bio.text.trim(),
        area: _area.text.trim(),
        city: _city.text.trim(),
        phone: _phone.text.trim(),
        email: email,
        isGrower: _grower,
        isBuyer: _buyer,
      );
      _showAlert('Profile saved. Neighbors will see the changes right away.');
    } on MarketFailure catch (e) {
      _showAlert(e.message, error: true);
    }
  }

  // Shows the alert at the top and scrolls up to it.
  void _showAlert(String message,
      {bool error = false, Map<String, String> errors = const {}}) {
    if (!mounted) return;
    setState(() {
      _saving = false;
      _errors = errors;
      _alert = (message: message, error: error);
    });
    if (_scroll.hasClients) {
      _scroll.animateTo(0,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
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
    final alert = _alert;
    return Scaffold(
      appBar: const BackTopBar(),
      body: ListView(
        controller: _scroll,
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
          if (user != null) ...[
            if (alert != null) ...[
              AppAlert(alert.message, error: alert.error),
              const SizedBox(height: 20),
            ],
            _SummaryCard(user: user, onViewPublic: _viewPublicProfile),
            const SizedBox(height: 20),
            ..._detailsForm(),
          ] else if (error != null) ...[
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

  // Figma: Profile details, Contact and the Save / Cancel actions.
  List<Widget> _detailsForm() {
    final colors = Theme.of(context).colorScheme;
    final roleError = _errors['roles'];
    return [
      FormSection(
        title: 'Profile details',
        subtitle: 'Shown on your profile, your listings and your forum posts.',
        children: [
          AppField(
            label: 'Display name',
            controller: _displayName,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
          ),
          AppField(
            label: 'Username',
            controller: _username,
            enabled: false,
            helper: 'Used in your profile link. Can’t be changed.',
          ),
          AppField(
            label: 'Bio',
            controller: _bio,
            hint: 'What you grow, where, and what you like to swap',
            multiline: true,
          ),
          AppField(
            label: 'Area',
            controller: _area,
            helper: 'Shown as an area, never your exact address.',
            textInputAction: TextInputAction.next,
          ),
          AppField(
            label: 'City',
            controller: _city,
            autofillHints: const [AutofillHints.addressCity],
            textInputAction: TextInputAction.next,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'How you use UrFunFarming',
                style: AppText.labelSmall.copyWith(color: colors.onSurface),
              ),
              const SizedBox(height: 8),
              RoleCard(
                title: 'I grow food',
                description: 'Gardens, a journal, care planning and harvest '
                    'listings.',
                selected: _grower,
                onChanged: (value) => setState(() => _grower = value),
              ),
              const SizedBox(height: 8),
              RoleCard(
                title: 'I buy local produce',
                description: 'Browse listings and contact growers for pickup.',
                selected: _buyer,
                onChanged: (value) => setState(() => _buyer = value),
              ),
              const SizedBox(height: 8),
              Text(
                roleError ?? 'Pick one or both.',
                style: AppText.caption.copyWith(
                  color: roleError == null
                      ? colors.onSurfaceVariant
                      : colors.error,
                ),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 20),
      FormSection(
        title: 'Contact',
        subtitle: 'Only signed-in members can see these, so buyers can '
            'arrange pickup with you.',
        children: [
          AppField(
            label: 'WhatsApp or phone',
            controller: _phone,
            hint: '+62 812 3456 7890',
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.next,
          ),
          AppField(
            label: 'Email',
            controller: _email,
            hint: 'you@example.com',
            error: _errors['email'],
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
      const SizedBox(height: 20),
      AppButton(
        label: _saving ? 'Saving…' : 'Save changes',
        onPressed: _saving ? null : _save,
        expand: true,
      ),
      const SizedBox(height: 3),
      TextButton(
        onPressed: _saving ? null : _cancel,
        style: TextButton.styleFrom(
          foregroundColor: colors.onSurfaceVariant,
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle:
              Theme.of(context).textTheme.labelLarge!.merge(AppText.button),
        ),
        child: const Text('Cancel'),
      ),
      // With Cancel's 44 px tap area, Figma's 20 px gap to the next card.
      const SizedBox(height: 8),
      _PasswordCard(auth: _auth),
      const SizedBox(height: 20),
      _DangerZone(onDelete: _openDeleteSheet),
    ];
  }

  void _openDeleteSheet() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      barrierColor: AppColors.forest.withAlpha(115), // 45%
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (_) => _DeleteSheet(auth: _auth),
    );
  }
}

/// Figma: Delete account (the danger zone card).
class _DangerZone extends StatelessWidget {
  const _DangerZone({required this.onDelete});

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      // With the 1 px border, Figma's 21 px to the content.
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DANGER ZONE',
            style: AppText.labelSmall.copyWith(color: colors.error),
          ),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              'Delete account',
              style: AppText.h3.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Permanently removes your account and everything you’ve added '
            'to UrFunFarming. This can’t be undone.',
            style: AppText.caption.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'Delete account…',
            onPressed: onDelete,
            style: AppButtonStyle.dangerOutline,
          ),
        ],
      ),
    );
  }
}

/// Figma: Delete account sheet. Asks for the password before deleting.
class _DeleteSheet extends StatefulWidget {
  const _DeleteSheet({required this.auth});

  final AuthApi auth;

  @override
  State<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<_DeleteSheet> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _alert;

  static const _removes = [
    'Your profile',
    'Your gardens and plants',
    'Journal entries and their photos',
    'Care tasks',
    'Market listings',
    'Your forum questions and answers',
  ];

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    if (_password.text.isEmpty) {
      setState(() {
        _error = 'This field is required.';
        _alert = null;
      });
      return;
    }
    setState(() {
      _error = null;
      _alert = null;
      _busy = true;
    });
    try {
      await widget.auth.deleteAccount(password: _password.text);
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _alert = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final alert = _alert;
    return SingleChildScrollView(
      // Above the keyboard while typing the password.
      padding: EdgeInsets.fromLTRB(
        24,
        10,
        24,
        34 + MediaQuery.viewInsetsOf(context).bottom,
      ),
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
                'assets/icons/trash.svg',
                size: 22,
                color: colors.error,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            header: true,
            child: Text(
              'Delete your account?',
              textAlign: TextAlign.center,
              style: AppText.h2.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'This permanently removes your account and everything below. '
            'This can’t be undone.',
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This removes',
                  style: AppText.labelSmall.copyWith(color: colors.error),
                ),
                for (final item in _removes) ...[
                  const SizedBox(height: 4),
                  Text(
                    '•  $item',
                    style: AppText.caption.copyWith(color: colors.onSurface),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppField(
            label: 'Type your password to confirm',
            controller: _password,
            hint: 'Your current password',
            error: _error,
            obscure: true,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _delete(),
          ),
          if (alert != null) ...[
            const SizedBox(height: 14),
            AppAlert(alert, error: true),
          ],
          const SizedBox(height: 14),
          AppButton(
            label: _busy ? 'Deleting…' : 'Delete my account',
            onPressed: _busy ? null : _delete,
            style: AppButtonStyle.danger,
            expand: true,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
            style: AppButtonStyle.outline,
            expand: true,
          ),
        ],
      ),
    );
  }
}

/// Figma: Change password.
class _PasswordCard extends StatefulWidget {
  const _PasswordCard({required this.auth});

  final AuthApi auth;

  @override
  State<_PasswordCard> createState() => _PasswordCardState();
}

class _PasswordCardState extends State<_PasswordCard> {
  final _old = TextEditingController();
  final _new1 = TextEditingController();
  final _new2 = TextEditingController();
  bool _busy = false;
  Map<String, String> _errors = {};
  String? _alert;

  // Django's wording.
  static const _required = 'This field is required.';
  static const _mismatch = 'The two password fields didn’t match.';

  @override
  void dispose() {
    _old.dispose();
    _new1.dispose();
    _new2.dispose();
    super.dispose();
  }

  Future<void> _update() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final errors = {
      if (_old.text.isEmpty) 'old': _required,
      if (_new1.text.isEmpty) 'new1': _required,
      if (_new2.text.isEmpty)
        'new2': _required
      else if (_new1.text.isNotEmpty && _new1.text != _new2.text)
        'new2': _mismatch,
    };
    setState(() {
      _errors = errors;
      _alert = null;
      _busy = errors.isEmpty;
    });
    if (errors.isNotEmpty) return;
    try {
      await widget.auth.changePassword(
        oldPassword: _old.text,
        newPassword1: _new1.text,
        newPassword2: _new2.text,
      );
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _alert = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final alert = _alert;
    return FormSection(
      title: 'Change password',
      subtitle: 'You’ll stay logged in on this device after changing it.',
      children: [
        AppField(
          label: 'Current password',
          controller: _old,
          hint: 'Your current password',
          error: _errors['old'],
          obscure: true,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.next,
        ),
        AppField(
          label: 'New password',
          controller: _new1,
          hint: '8+ characters',
          helper: 'Not too similar to your username, and not only numbers.',
          error: _errors['new1'],
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
        ),
        AppField(
          label: 'Confirm new password',
          controller: _new2,
          hint: 'Type it again',
          error: _errors['new2'],
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _update(),
        ),
        if (alert != null) AppAlert(alert, error: true),
        AppButton(
          label: _busy ? 'Updating…' : 'Update password',
          onPressed: _busy ? null : _update,
          style: AppButtonStyle.outline,
          expand: true,
        ),
      ],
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
      // With the 1 px border, Figma's 21 px to the content.
      padding: const EdgeInsets.all(20),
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
              // Shrinks with large text so it stays inside the circle. Left
              // out without a name: FittedBox cannot lay out empty text on
              // Flutter 3.24.5.
              child: initialsOf(user.displayName).isEmpty
                  ? null
                  : FittedBox(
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
