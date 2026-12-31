import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/remembered_login_store.dart';
import '../../domain/models/register_request.dart';
import '../widgets/auth_layout.dart';
import '../widgets/login_feedback.dart';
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
  int? _attemptsRemaining;
  DateTime? _lockedUntil;
  Timer? _cooldownTimer;
  final _cooldownSeconds = ValueNotifier<int>(0);
  DialogRoute<void>? _cooldownDialog;

  DateTime _now() => widget.now?.call() ?? DateTime.now();
  bool get _locked => _cooldownSeconds.value > 0;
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
      _attemptsRemaining = null;
      _lockedUntil = _now().add(Duration(seconds: seconds));
      _cooldownSeconds.value = seconds;
      _password.clear();
    });
    _showCooldownDialog();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final remaining = _secondsUntilUnlock();
      if (remaining != _cooldownSeconds.value) {
        setState(() => _cooldownSeconds.value = remaining);
      }
      if (remaining == 0) {
        _cooldownTimer?.cancel();
        _lockedUntil = null;
        final dialog = _cooldownDialog;
        final navigator = dialog?.navigator;
        if (dialog != null && navigator != null && dialog.isActive) {
          if (dialog.isCurrent) {
            navigator.pop();
          } else {
            navigator.removeRoute(dialog);
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText('You can try signing in again.'),
          ),
        );
      }
    });
  }

  void _showCooldownDialog() {
    if (_cooldownDialog != null) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ValueListenableBuilder<int>(
            valueListenable: _cooldownSeconds,
            builder: (_, remaining, child) =>
                LoginCooldownNotice(remainingSeconds: remaining),
          ),
        ),
      ),
    );
    _cooldownDialog = route;
    // Dismissing the dialog never clears the server-enforced lock. The same
    // countdown remains inline, so the user can still see the remaining time.
    unawaited(navigator.push(route).then<void>((_) {
      if (_cooldownDialog == route) {
        _cooldownDialog = null;
        if (mounted) setState(() {});
      }
    }));
  }

  String? _errorMessage(BuildContext context) {
    final attempts = _attemptsRemaining;
    if (attempts != null) {
      final prefix = context.tr('Incorrect username or password.');
      final suffix = context.tr(
        attempts == 1
            ? 'attempt left before a 5-minute wait.'
            : 'attempts left before a 5-minute wait.',
      );
      return '$prefix $attempts $suffix';
    }
    return _error == null ? null : context.tr(_error!);
  }

  Widget _buildErrorNotice(BuildContext context) {
    final message = _errorMessage(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        axisAlignment: -1,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: message == null
          ? const SizedBox.shrink(key: ValueKey('no-login-error'))
          : Padding(
              key: ValueKey(message),
              padding: const EdgeInsets.only(bottom: 10),
              child: LoginErrorNotice(message: message),
            ),
    );
  }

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
    _cooldownSeconds.dispose();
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
      _attemptsRemaining = null;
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
          setState(() {
            _error = error.message;
            _attemptsRemaining = error.statusCode == 401
                ? error.attemptsRemaining
                : null;
          });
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
              onChanged: (_) {
                if (_error != null || _attemptsRemaining != null) {
                  setState(() {
                    _error = null;
                    _attemptsRemaining = null;
                  });
                }
              },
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
            if (_locked && _cooldownDialog == null)
              LoginCooldownNotice(remainingSeconds: _cooldownSeconds.value),
            _buildErrorNotice(context),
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
