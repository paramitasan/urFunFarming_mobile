// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/auth/screens/login_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';
import 'package:urfunfarming_mobile/widgets/role_card.dart';
import 'package:urfunfarming_mobile/widgets/switch_link.dart';

/// Create an account with the fields of the website's RegisterForm, then
/// log in with it. The session lands on [api] and the page closes with true.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.api,
    this.grower = false,
    this.buyer = false,
    this.onLoggedIn,
  });

  final MarketApi api;

  /// Called once logged in, even if the page was closed before the reply.
  final VoidCallback? onLoggedIn;

  /// The roles ticked when the page opens.
  final bool grower;
  final bool buyer;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _displayName = TextEditingController();
  final _username = TextEditingController();
  final _password1 = TextEditingController();
  final _password2 = TextEditingController();
  late bool _grower = widget.grower;
  late bool _buyer = widget.buyer;
  bool _busy = false;

  // Messages per field, as the server names them; "__all__" goes in the
  // alert.
  Map<String, String> _errors = {};

  // The website's wording (accounts/forms.py).
  static const _required = 'This field is required.';
  static const _roleError = 'Pick at least one role: growing, buying, or both.';

  @override
  void dispose() {
    _displayName.dispose();
    _username.dispose();
    _password1.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final errors = {
      if (_displayName.text.trim().isEmpty) 'display_name': _required,
      if (_username.text.trim().isEmpty) 'username': _required,
      if (_password1.text.isEmpty) 'password1': _required,
      if (_password2.text.isEmpty) 'password2': _required,
      if (!_grower && !_buyer) 'roles': _roleError,
    };
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      await AuthApi(widget.api).register(
        displayName: _displayName.text,
        username: _username.text,
        password1: _password1.text,
        password2: _password2.text,
        isGrower: _grower,
        isBuyer: _buyer,
      );
      widget.onLoggedIn?.call();
      if (mounted) Navigator.of(context).pop(true);
    } on FormFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = {
          for (final MapEntry(:key, :value) in e.fields.entries)
            // The server's role rule comes under "__all__"; show it by the
            // role cards, as the app's own check does.
            if (value.contains(_roleError))
              'roles': _roleError
            else
              key: value.join(' '),
        };
      });
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _errors = {'__all__': e.message};
        });
      }
    }
  }

  Future<void> _openLogin() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LoginPage(api: widget.api, onLoggedIn: widget.onLoggedIn),
      ),
    );
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final alert = _errors['__all__'];
    final roleError = _errors['roles'];
    return Scaffold(
      appBar: const BackTopBar(),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const FormPageHeading(
              title: 'Create your account',
              subtitle: 'One account works for growing and buying. Pick what '
                  'fits now, add the other later.',
            ),
            const SizedBox(height: 20),
            if (alert != null) ...[
              AppAlert(alert, error: true),
              const SizedBox(height: 20),
            ],
            FormSection(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'How will you use UrFunFarming?',
                      style:
                          AppText.labelSmall.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: 6),
                    RoleCard(
                      title: 'I grow food',
                      description: 'Gardens, a journal, care planning and '
                          'harvest listings.',
                      selected: _grower,
                      onChanged: (value) => setState(() => _grower = value),
                    ),
                    const SizedBox(height: 10),
                    RoleCard(
                      title: 'I buy local produce',
                      description:
                          'Browse listings and contact growers for pickup.',
                      selected: _buyer,
                      onChanged: (value) => setState(() => _buyer = value),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      roleError ?? 'Pick one or both.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: roleError == null
                            ? colors.onSurfaceVariant
                            : colors.error,
                      ),
                    ),
                  ],
                ),
                AppField(
                  label: 'Display name',
                  controller: _displayName,
                  hint: 'How neighbors will see you',
                  error: _errors['display_name'],
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                ),
                AppField(
                  label: 'Username',
                  controller: _username,
                  hint: 'Letters, numbers and _ only',
                  error: _errors['username'],
                  autofillHints: const [AutofillHints.newUsername],
                  textInputAction: TextInputAction.next,
                ),
                AppField(
                  label: 'Password',
                  controller: _password1,
                  hint: '8+ characters',
                  error: _errors['password1'],
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                ),
                AppField(
                  label: 'Confirm password',
                  controller: _password2,
                  hint: 'Type it again',
                  error: _errors['password2'],
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppButton(
              label: _busy ? 'Creating account…' : 'Create account',
              onPressed: _busy ? null : _submit,
              expand: true,
            ),
            const SizedBox(height: 12),
            SwitchLink(
              question: 'Already have an account?',
              action: 'Log in',
              onPressed: _busy ? null : _openLogin,
            ),
          ],
        ),
      ),
    );
  }
}
