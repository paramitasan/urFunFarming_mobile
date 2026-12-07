// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/auth/auth_api.dart';
import 'package:urfunfarming_mobile/auth/screens/register_page.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/widgets/app_alert.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';
import 'package:urfunfarming_mobile/widgets/app_field.dart';
import 'package:urfunfarming_mobile/widgets/back_top_bar.dart';
import 'package:urfunfarming_mobile/widgets/form_section.dart';
import 'package:urfunfarming_mobile/widgets/switch_link.dart';

/// Log in with a username and password. The session lands on [api], the
/// app's shared MarketApi, and the page closes with true.
///
/// Built from the Figma parts; wording from the website's login page.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, this.onLoggedIn});

  final MarketApi api;

  /// Called once logged in, even if the page was closed before the reply.
  final VoidCallback? onLoggedIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _usernameError;
  String? _passwordError;

  static const _required = 'This field is required.';

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _usernameError = _username.text.trim().isEmpty ? _required : null;
      _passwordError = _password.text.isEmpty ? _required : null;
    });
    if (_usernameError != null || _passwordError != null) return;
    setState(() => _busy = true);
    try {
      await widget.api.login(_username.text, _password.text);
      widget.onLoggedIn?.call();
      if (mounted) Navigator.of(context).pop(true);
    } on MarketFailure catch (e) {
      if (mounted) {
        setState(() {
          // The server allows 10 tries a minute; its own text names seconds.
          _error = e.status == 429 ? AuthApi.tooManyAttempts : e.message;
          _busy = false;
        });
      }
    } catch (_) {
      // A reply without a token or a name; keep the form usable.
      if (mounted) {
        setState(() {
          _error = 'The server sent an unexpected reply. Try again.';
          _busy = false;
        });
      }
    }
  }

  Future<void> _openRegister() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            RegisterPage(api: widget.api, onLoggedIn: widget.onLoggedIn),
      ),
    );
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: const BackTopBar(),
      body: AutofillGroup(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            const FormPageHeading(
              title: 'Welcome back',
              subtitle: 'Log in to check on your gardens, listings and '
                  'questions.',
            ),
            const SizedBox(height: 20),
            if (error != null) ...[
              AppAlert(error, error: true),
              const SizedBox(height: 20),
            ],
            FormSection(
              children: [
                AppField(
                  label: 'Username',
                  controller: _username,
                  hint: 'e.g. idris_k',
                  error: _usernameError,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                ),
                AppField(
                  label: 'Password',
                  controller: _password,
                  hint: 'Your password',
                  error: _passwordError,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppButton(
              label: _busy ? 'Logging in…' : 'Log in',
              onPressed: _busy ? null : _submit,
              expand: true,
            ),
            const SizedBox(height: 12),
            SwitchLink(
              question: 'New to UrFunFarming?',
              action: 'Create an account',
              onPressed: _busy ? null : _openRegister,
            ),
          ],
        ),
      ),
    );
  }
}
