import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../shared/localization/app_language.dart';

import '../../data/repositories/auth_repository.dart';
import '../../domain/models/register_request.dart';
import '../widgets/auth_layout.dart';
import '../widgets/social_auth_buttons.dart';
import 'login_screen.dart';
import '../../../../shared/theme/app_theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.repository = const AuthRepository(),
    this.onSignIn,
  });

  final AuthRepository repository;
  final VoidCallback? onSignIn;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _blue = AppColors.primary;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _confirmationKey = GlobalKey<FormFieldState<String>>();
  static final _phoneFormatter = TextInputFormatter.withFunction((
    oldValue,
    newValue,
  ) {
    // Allow up to nine national digits, without silently truncating pasted input.
    if (RegExp(r'^[0-9]{0,9}$').hasMatch(newValue.text)) return newValue;
    final normalized = RegisterRequest.normalizePhoneNumber(newValue.text);
    if (normalized == null) return oldValue;
    final national = normalized.substring(4);
    return TextEditingValue(
      text: national,
      selection: TextSelection.collapsed(offset: national.length),
    );
  });
  UserRole _role = UserRole.customer;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _submitting = false;
  String? _error;
  bool _registered = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _signIn() {
    if (widget.onSignIn case final callback?) {
      callback();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(
            repository: widget.repository,
            initialEmail: _email.text.trim(),
          ),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final valid = _formKey.currentState!.validate();
    setState(() {
      _showTermsError = !_acceptedTerms;
      _error = null;
    });
    if (!valid || !_acceptedTerms) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await widget.repository.register(
        RegisterRequest(
          fullName: _name.text,
          email: _email.text,
          phoneNumber: '+255${_phone.text}',
          password: _password.text,
          role: _role,
        ),
      );
      if (!mounted) return;
      _password.clear();
      _confirmPassword.clear();
      setState(() => _registered = true);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to create your account. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showTerms() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LocalizedText('Terms & Conditions'),
        content: const LocalizedText(
          'The StadiFix terms are not available yet. Please review the published terms before creating an account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const LocalizedText('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: 'Create Account',
    subtitle: 'Join the StadiFix community.',
    compact: true,
    child: AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_registered) ...[
              const SizedBox(height: 22),
              const Icon(
                Icons.check_circle_outline_rounded,
                color: _blue,
                size: 64,
              ),
              const SizedBox(height: 16),
              const LocalizedText(
                'Account created. Sign in to continue. Email and phone are not verified yet.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 15),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _signIn,
                style: authPrimaryButtonStyle(),
                child: const LocalizedText('Sign In'),
              ),
            ] else ...[
              TextFormField(
                key: const ValueKey('register-name'),
                controller: _name,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                enabled: !_submitting,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: (value) =>
                    context.trNullable(RegisterRequest.validateName(value)),
                decoration: authFieldDecoration(context.tr('Full Name'))
                    .copyWith(errorMaxLines: 3),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('register-email'),
                controller: _email,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                enabled: !_submitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                validator: (value) => context.trNullable(
                  RegisterRequest.validateRegistrationEmail(value),
                ),
                decoration: authFieldDecoration(context.tr('Email'))
                    .copyWith(errorMaxLines: 3),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('register-phone'),
                controller: _phone,
                inputFormatters: [_phoneFormatter],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                enabled: !_submitting,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumberNational],
                validator: (value) => context.trNullable(
                  RegisterRequest.validateNationalPhoneNumber(value),
                ),
                decoration:
                    authFieldDecoration(
                      context.tr('Phone number'),
                      hint: '712 345 678',
                    ).copyWith(
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      prefixIconConstraints: const BoxConstraints(
                        minHeight: 48,
                      ),
                      prefixIcon: const Padding(
                        padding: EdgeInsetsDirectional.only(start: 16, end: 10),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            '+255',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      errorMaxLines: 3,
                    ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                validator: (value) => value == null
                    ? context.tr('Select an account type.')
                    : null,
                isExpanded: true,
                decoration: authFieldDecoration(context.tr('Account Type')),
                items: UserRole.values
                    .map(
                      (role) => DropdownMenuItem(
                        value: role,
                        child: LocalizedText(
                          role.label,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _submitting
                    ? null
                    : (role) {
                        if (role != null) setState(() => _role = role);
                      },
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('register-password'),
                controller: _password,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                enabled: !_submitting,
                obscureText: _obscurePassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) =>
                    context.trNullable(RegisterRequest.validatePassword(value)),
                onChanged: (_) {
                  if (_confirmPassword.text.isNotEmpty) {
                    _confirmationKey.currentState?.validate();
                  }
                },
                decoration: authFieldDecoration(
                  context.tr('Password'),
                  hint: context.tr('At least 12 characters'),
                  suffix: IconButton(
                    tooltip: context.tr(
                      _obscurePassword ? 'Show password' : 'Hide password',
                    ),
                    onPressed: _submitting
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
              const SizedBox(height: 10),
              TextFormField(
                key: _confirmationKey,
                controller: _confirmPassword,
                enabled: !_submitting,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                obscureText: _obscureConfirmation,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) => context.trNullable(
                  RegisterRequest.validatePasswordConfirmation(
                    value,
                    _password.text,
                  ),
                ),
                onFieldSubmitted: (_) => _submit(),
                decoration: authFieldDecoration(
                  context.tr('Confirm password'),
                  suffix: IconButton(
                    tooltip: context.tr(
                      _obscureConfirmation ? 'Show password' : 'Hide password',
                    ),
                    onPressed: _submitting
                        ? null
                        : () => setState(
                            () => _obscureConfirmation = !_obscureConfirmation,
                          ),
                    icon: Icon(
                      _obscureConfirmation
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.muted,
                      size: 21,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                value: _acceptedTerms,
                onChanged: _submitting
                    ? null
                    : (value) => setState(() {
                        _acceptedTerms = value ?? false;
                        _showTermsError = !_acceptedTerms;
                      }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                activeColor: _blue,
                dense: true,
                title: const LocalizedText(
                  'I agree to the Terms & Conditions',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _submitting ? null : _showTerms,
                  child: const LocalizedText(
                    'Read Terms & Conditions',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              if (_showTermsError)
                const LocalizedText(
                  'Please accept the Terms & Conditions.',
                  style: TextStyle(color: Color(0xFFBA1A1A), fontSize: 12),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: LocalizedText(
                      _error!,
                      style: const TextStyle(color: Color(0xFFBA1A1A)),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: authPrimaryButtonStyle(),
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Creating account',
                        ),
                      )
                    : const LocalizedText('Sign Up'),
              ),
              const SizedBox(height: 8),
              const LocalizedText(
                'Development registration. Email and phone verification are not connected yet.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              SocialAuthButtons(
                enabled: !_submitting,
                keepAppearanceWhileDisabled: _submitting,
              ),
              const SizedBox(height: 4),
              AuthPageLink(
                prompt: 'Already have an account?',
                action: 'Sign In',
                onPressed: _submitting ? null : _signIn,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
