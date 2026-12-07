import 'dart:async';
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

/// The logged-in user's profile, opened from the avatar menu. Loads and
/// saves /api/auth/profile/; closes itself once the account is deleted.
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
  AccountProfile? _profile;
  String? _loadError;

  final _displayName = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  // Shows the picked village; _location is the code that is saved.
  final _area = TextEditingController();
  String _location = '';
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
  static const _checkFields = 'Some fields need another look.';

  // The server's field names, and the ones this form marks.
  static const _serverFields = [
    ('display_name', 'display_name'),
    ('bio', 'bio'),
    ('location', 'location'),
    ('phone', 'phone'),
    ('contact_email', 'email'),
  ];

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
      final profile = await _auth.profile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _reset(profile);
      });
    } on MarketFailure catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  // Back to what was loaded, as the website's Cancel link does.
  void _reset(AccountProfile profile) {
    _displayName.text = profile.displayName;
    _username.text = profile.username;
    _bio.text = profile.bio;
    _area.text = profile.place;
    _location = profile.location;
    _phone.text = profile.phone;
    _email.text = profile.email;
    _grower = profile.isGrower;
    _buyer = profile.isBuyer;
    _errors = {};
    _alert = null;
  }

  void _cancel() {
    final profile = _profile;
    if (profile == null || _saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _reset(profile));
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
      _showAlert(_checkFields, error: true, errors: errors);
      return;
    }
    setState(() {
      _errors = {};
      _saving = true;
    });
    try {
      final saved = await _auth.saveProfile(
        displayName: _displayName.text,
        bio: _bio.text,
        location: _location,
        phone: _phone.text,
        email: email,
        isGrower: _grower,
        isBuyer: _buyer,
      );
      if (!mounted) return;
      setState(() {
        _profile = saved;
        _reset(saved);
      });
      _showAlert('Profile saved. Neighbors will see the changes right away.');
    } on FormFailure catch (e) {
      _showAlert(
        e.fields.containsKey('__all__') ? e.message : _checkFields,
        error: true,
        errors: {
          for (final (server, local) in _serverFields)
            if (e[server] case final message?) local: message,
          if (e.fields['__all__']?.contains(_roleError) ?? false)
            'roles': _roleError,
        },
      );
    } on MarketFailure catch (e) {
      _showAlert(e.message, error: true);
    }
  }

  Future<void> _pickArea() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final place = await _showSheet<Place>(
        _AreaSheet(auth: _auth, hasArea: _location.isNotEmpty));
    if (place == null || !mounted) return;
    setState(() {
      _location = place.code;
      _area.text = place.label;
      _errors = {..._errors}..remove('location');
    });
  }

  Future<T?> _showSheet<T>(Widget sheet) => showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        barrierColor: AppColors.forest.withAlpha(115), // 45%
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
        ),
        builder: (_) => sheet,
      );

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
    final user = _profile?.user;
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
            error: _errors['display_name'],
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
            error: _errors['bio'],
            multiline: true,
          ),
          // The server takes a village from its list, not typed text.
          AppField(
            label: 'Your area',
            controller: _area,
            hint: 'Choose your area',
            helper: 'Used for local weather. Others see only the district '
                'and city, never your address.',
            error: _errors['location'],
            onTap: _pickArea,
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
            error: _errors['phone'],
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

  Future<void> _openDeleteSheet() async {
    FocusScope.of(context).unfocus();
    final deleted = await _showSheet<bool>(_DeleteSheet(auth: _auth));
    if (deleted != true || !mounted) return;
    // The session is gone: back to the app as a visitor.
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
          const SnackBar(content: Text('Your account was deleted.')));
  }
}

/// Picks the profile's area from the server's villages. Closes with the
/// chosen [Place], or an empty one to clear the area.
class _AreaSheet extends StatefulWidget {
  const _AreaSheet({required this.auth, required this.hasArea});

  final AuthApi auth;
  final bool hasArea;

  @override
  State<_AreaSheet> createState() => _AreaSheetState();
}

class _AreaSheetState extends State<_AreaSheet> {
  final _search = TextEditingController();
  Timer? _wait;
  // Counts searches, so an older reply never replaces a newer one.
  int _asked = 0;
  bool _busy = false;
  List<Place> _results = const [];
  String? _message;

  @override
  void dispose() {
    _wait?.cancel();
    _search.dispose();
    super.dispose();
  }

  // Waits for a pause in typing before asking the server.
  void _changed(String text) {
    _wait?.cancel();
    _asked++;
    final query = text.trim();
    setState(() {
      _results = const [];
      _message = null;
      _busy = query.length >= 2;
    });
    if (_busy) {
      _wait = Timer(const Duration(milliseconds: 300), () => _find(query));
    }
  }

  Future<void> _find(String query) async {
    final asked = _asked;
    try {
      final results = await widget.auth.locations(query);
      if (!mounted || asked != _asked) return;
      setState(() {
        _busy = false;
        _results = results;
        _message = results.isEmpty ? 'No villages match “$query”.' : null;
      });
    } on MarketFailure catch (e) {
      if (!mounted || asked != _asked) return;
      setState(() {
        _busy = false;
        _message = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = _message ??
        (_search.text.trim().length < 2 ? 'Type at least 2 letters.' : null);
    return SingleChildScrollView(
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
          Semantics(
            header: true,
            child: Text(
              'Choose your area',
              textAlign: TextAlign.center,
              style: AppText.h2.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Search for your village, district or city in Jabodetabek.',
            textAlign: TextAlign.center,
            style: AppText.small.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            autofocus: true,
            onChanged: _changed,
            textInputAction: TextInputAction.search,
            style: AppText.small.copyWith(color: colors.onSurface),
            decoration: InputDecoration(
              hintText: 'Search, for example Tebet',
              hintStyle: AppText.small.copyWith(color: colors.onSurfaceVariant),
              prefixIcon: Icon(Icons.search, color: colors.onSurfaceVariant),
              filled: true,
              fillColor: colors.surfaceContainerLowest,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 13.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.small.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          for (final place in _results)
            InkWell(
              onTap: () => Navigator.of(context).pop(place),
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                  child: Text(
                    place.label,
                    style: AppText.small.copyWith(color: colors.onSurface),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          if (widget.hasArea) ...[
            AppButton(
              label: 'Remove my area',
              onPressed: () => Navigator.of(context).pop(const Place('', '')),
              style: AppButtonStyle.outline,
              expand: true,
            ),
            const SizedBox(height: 10),
          ],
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
      if (mounted) Navigator.of(context).pop(true);
    } on MarketFailure catch (e) {
      if (!mounted) return;
      final form = e is FormFailure ? e : null;
      setState(() {
        _busy = false;
        // A wrong password goes under the field; anything else up here.
        _error = form?['password'];
        _alert = _error == null || form!.fields.containsKey('__all__')
            ? e.message
            : null;
      });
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
  ({String message, bool error})? _alert;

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
      if (!mounted) return;
      for (final c in [_old, _new1, _new2]) {
        c.clear();
      }
      setState(() {
        _busy = false;
        _alert = (message: 'Password updated.', error: false);
      });
    } on FormFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = {
          if (e['old_password'] case final m?) 'old': m,
          if (e['new_password1'] case final m?) 'new1': m,
          if (e['new_password2'] case final m?) 'new2': m,
        };
        _alert = _errors.isEmpty || e.fields.containsKey('__all__')
            ? (message: e.message, error: true)
            : null;
      });
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _alert = (message: e.message, error: true);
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
        if (alert != null) AppAlert(alert.message, error: alert.error),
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

/// Figma: Identity. Avatar, name, @username and role tags. "Member since"
/// is left out: the API does not return it.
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
