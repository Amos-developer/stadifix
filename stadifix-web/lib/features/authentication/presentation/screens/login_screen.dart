import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../service_discovery/presentation/screens/home_screen.dart';
import '../../data/repositories/remembered_login_store.dart';
import '../../domain/models/register_request.dart';
import '../../../provider/presentation/screens/provider_entry_screen.dart';
import '../widgets/auth_layout.dart';
import '../widgets/social_auth_buttons.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.rememberedLogin = const RememberedLoginStore(),
    this.initialRole = UserRole.customer,
  });

  final RememberedLoginStore rememberedLogin;
  final UserRole initialRole;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberEmail = false;
  bool _rememberChanged = false;
  bool _submitting = false;
  late UserRole _role;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
    _restoreEmail();
  }

  Future<void> _restoreEmail() async {
    try {
      final email = await widget.rememberedLogin.readEmail();
      if (!mounted ||
          _rememberChanged ||
          _submitting ||
          email == null ||
          email.isEmpty) {
        return;
      }
      setState(() {
        _rememberEmail = true;
        if (_email.text.isEmpty) _email.text = email;
      });
    } catch (_) {
      // A storage error must never prevent entry into the frontend preview.
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await widget.rememberedLogin.saveEmail(
        _rememberEmail ? _email.text : null,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('Your email preference could not be saved.'),
          ),
        );
      }
    }
    if (!mounted) return;
    // Frontend preview: credentials are never validated or sent; passwords are never saved.
    final initialEmail = _email.text.trim();
    if (_role == UserRole.provider) {
      _password.clear();
      setState(() => _submitting = false);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProviderEntryScreen(email: initialEmail),
        ),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => HomeScreen(initialEmail: initialEmail),
      ),
    );
  }

  Future<void> _forgotPassword() async {
    FocusScope.of(context).unfocus();
    final initialEmail = _email.text.trim();
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(initialEmail: initialEmail),
      ),
    );
    if (!mounted || email == null) return;
    _email.text = email;
    _password.clear();
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: 'Sign in',
    subtitle: _role == UserRole.provider
        ? 'Manage your professional services.'
        : 'Find trusted local professionals.',
    child: AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<UserRole>(
            key: const ValueKey('login-role'),
            initialValue: _role,
            isExpanded: true,
            decoration: authFieldDecoration(context.tr('Account Type')),
            items: [
              for (final role in UserRole.values)
                DropdownMenuItem(value: role, child: LocalizedText(role.label)),
            ],
            onChanged: _submitting
                ? null
                : (role) {
                    if (role != null) setState(() => _role = role);
                  },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            enabled: !_submitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            autocorrect: false,
            decoration: authFieldDecoration(context.tr('Email')),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            enabled: !_submitting,
            obscureText: _obscurePassword,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: authFieldDecoration(
              context.tr('Password'),
              suffix: IconButton(
                tooltip: context.tr(
                  _obscurePassword ? 'Show password' : 'Hide password',
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.muted,
                  size: 21,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _submitting ? null : _forgotPassword,
              child: const LocalizedText(
                'Forgot Password?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          CheckboxListTile(
            value: _rememberEmail,
            onChanged: _submitting
                ? null
                : (value) => setState(() {
                    _rememberChanged = true;
                    _rememberEmail = value ?? false;
                  }),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            title: const LocalizedText(
              'Save email and login on this device',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
            subtitle: const LocalizedText(
              'Your email only. Passwords are not saved.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
            activeColor: AppColors.primary,
            dense: true,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: authPrimaryButtonStyle(),
            child: _submitting
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Signing in',
                    ),
                  )
                : const LocalizedText('Sign In'),
          ),
          const SizedBox(height: 8),
          const LocalizedText(
            'Preview mode: credentials are optional.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          SocialAuthButtons(enabled: !_submitting),
          const SizedBox(height: 4),
          AuthPageLink(
            prompt: "Don't have an account?",
            action: 'Sign Up',
            onPressed: _submitting
                ? null
                : () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const RegisterScreen(),
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}
