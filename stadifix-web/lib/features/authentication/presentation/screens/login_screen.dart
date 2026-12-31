import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/remembered_login_store.dart';
import '../../domain/models/register_request.dart';
import '../widgets/auth_layout.dart';
import '../widgets/social_auth_buttons.dart';
import 'authenticated_workspace.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.rememberedLogin = const RememberedLoginStore(),
    this.repository = const AuthRepository(),
    this.initialEmail = '',
    this.now,
  });
  final RememberedLoginStore rememberedLogin;
  final AuthRepository repository;
  final String initialEmail;
  final DateTime Function()? now;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _obscurePassword = true,
      _rememberEmail = false,
      _rememberChanged = false,
      _submitting = false;
  String? _error;
  DateTime? _lockedUntil;
  Timer? _cooldownTimer;
  int _remainingSeconds = 0;

  DateTime _now() => widget.now?.call() ?? DateTime.now();
  bool get _locked => _remainingSeconds > 0;
  bool get _disabled => _submitting || _locked;

  int _secondsUntilUnlock() {
    final until = _lockedUntil;
    if (until == null) return 0;
    final milliseconds = until.difference(_now()).inMilliseconds;
    return milliseconds <= 0 ? 0 : (milliseconds + 999) ~/ 1000;
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() {
      _error = null;
      _lockedUntil = _now().add(Duration(seconds: seconds));
      _remainingSeconds = seconds;
      _password.clear();
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final remaining = _secondsUntilUnlock();
      if (remaining != _remainingSeconds) {
        setState(() => _remainingSeconds = remaining);
      }
      if (remaining == 0) {
        _cooldownTimer?.cancel();
        _lockedUntil = null;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('You can try signing in again.'),
          ),
        );
      }
    });
  }

  String get _countdown {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _lockoutNotice(BuildContext context) => Container(
    key: const ValueKey('login-lockout'),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.primary.withValues(alpha: .25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.lock_clock_outlined,
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: const LocalizedText(
                  'Sign-in temporarily locked',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const LocalizedText(
          'Too many failed attempts. For your security, please wait before trying again.',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: LocalizedText(
                'Try again in',
                style: TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              _countdown,
              key: const ValueKey('login-countdown'),
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: (_remainingSeconds / 300).clamp(0.0, 1.0).toDouble(),
            color: AppColors.primary,
            backgroundColor: AppColors.primary.withValues(alpha: .12),
            minHeight: 4,
          ),
        ),
      ],
    ),
  );

  @override
  void initState() {
    super.initState();
    _email.text = widget.initialEmail;
    _restoreEmail();
  }

  Future<void> _restoreEmail() async {
    try {
      final email = await widget.rememberedLogin.readEmail();
      if (!mounted ||
          _rememberChanged ||
          _disabled ||
          email == null ||
          email.isEmpty) {
        return;
      }
      setState(() {
        if (_email.text.isEmpty) _email.text = email;
        _rememberEmail =
            _email.text.trim().toLowerCase() == email.toLowerCase();
      });
    } catch (_) {
      // Preference failure does not bypass authentication.
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_disabled || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final session = await widget.repository.login(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) {
        session.clear();
        return;
      }
      _password.clear();
      try {
        await widget.rememberedLogin.saveEmail(
          _rememberEmail ? session.user.email : null,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: LocalizedText(
                'Your email preference could not be saved.',
              ),
            ),
          );
        }
      }
      if (!mounted) {
        session.clear();
        return;
      }
      if (!session.isActive) {
        session.clear();
        throw const AuthException(
          'Your session has expired. Please sign in again.',
        );
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => AuthenticatedWorkspace(
            session: session,
            repository: widget.repository,
            rememberedLogin: widget.rememberedLogin,
          ),
        ),
        (_) => false,
      );
    } on AuthException catch (error) {
      if (mounted) {
        final seconds = error.retryAfterSeconds;
        if (error.statusCode == 429 && seconds != null && seconds > 0) {
          _startCooldown(seconds);
        } else {
          setState(() => _error = error.message);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Unable to sign in. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _forgotPassword() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: LocalizedText('Password recovery is not connected yet.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: 'Sign in',
    subtitle: 'Find trusted local professionals.',
    child: AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('login-email'),
              controller: _email,
              enabled: !_disabled,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              autocorrect: false,
              validator: (value) =>
                  context.trNullable(RegisterRequest.validateEmail(value)),
              decoration: authFieldDecoration(context.tr('Email')),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: _password,
              enabled: !_disabled,
              obscureText: _obscurePassword,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => (value ?? '').isEmpty
                  ? context.tr('Enter your password.')
                  : null,
              decoration: authFieldDecoration(
                context.tr('Password'),
                suffix: IconButton(
                  tooltip: context.tr(
                    _obscurePassword ? 'Show password' : 'Hide password',
                  ),
                  onPressed: _disabled
                      ? null
                      : () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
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
                'Remember email on this device',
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
            if (_locked) _lockoutNotice(context),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  liveRegion: true,
                  child: LocalizedText(
                    _error!,
                    style: const TextStyle(color: Color(0xFFBA1A1A)),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey('login-submit'),
              onPressed: _disabled ? null : _submit,
              style: authPrimaryButtonStyle(),
              child: _submitting
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Signing in',
                      ),
                    )
                  : LocalizedText(_locked ? 'Please wait' : 'Sign In'),
            ),
            const SizedBox(height: 16),
            SocialAuthButtons(
              enabled: !_disabled,
              keepAppearanceWhileDisabled: _submitting && !_locked,
            ),
            const SizedBox(height: 4),
            AuthPageLink(
              prompt: "Don't have an account?",
              action: 'Sign Up',
              onPressed: _submitting
                  ? null
                  : () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RegisterScreen(repository: widget.repository),
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
