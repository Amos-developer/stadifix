import 'dart:convert';

enum UserRole {
  customer('CUSTOMER', 'Customer'),
  provider('PROVIDER', 'Service provider');

  const UserRole(this.apiValue, this.label);
  final String apiValue, label;
}

class RegisterRequest {
  const RegisterRequest({
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.password,
    required this.role,
  });
  final String fullName, email, phoneNumber, password;
  final UserRole role;

  Map<String, String> toJson() => {
    'fullName': fullName.trim(),
    'email': email.trim().toLowerCase(),
    'phoneNumber': normalizePhoneNumber(phoneNumber) ?? phoneNumber.trim(),
    'password': password,
    'role': role.apiValue,
  };
  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    return name.length < 2 ||
            name.length > 120 ||
            name.codeUnits.any(
              (unit) => unit < 32 || (unit >= 127 && unit <= 159),
            )
        ? 'Enter a name between 2 and 120 characters.'
        : null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    return email.length > 254 ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? 'Enter a valid email address.'
        : null;
  }

  // Keep the login validator unchanged; registration also checks dot/label rules.
  static String? validateRegistrationEmail(String? value) {
    final basicError = validateEmail(value);
    if (basicError != null) return basicError;
    final parts = value!.trim().split('@');
    final local = parts.first;
    final labels = parts.last.split('.');
    if (local.length > 64 ||
        local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..') ||
        !RegExp(r"^[a-zA-Z0-9!#$%&'*+/=?^_`{|}~.-]+$").hasMatch(local) ||
        labels.any(
          (label) =>
              label.isEmpty ||
              label.length > 63 ||
              label.startsWith('-') ||
              label.endsWith('-') ||
              !RegExp(r'^[a-zA-Z0-9-]+$').hasMatch(label),
        )) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? validateNationalPhoneNumber(String? digits) =>
      RegExp(r'^[67][0-9]{8}$').hasMatch(digits ?? '')
      ? null
      : 'Enter 9 digits starting with 6 or 7.';

  static String? validatePasswordConfirmation(
    String? confirmation,
    String password,
  ) {
    if (confirmation == null || confirmation.isEmpty) {
      return 'Confirm your password.';
    }
    return confirmation == password ? null : 'Passwords do not match.';
  }

  static String? normalizePhoneNumber(String? input) {
    final compact = (input ?? '').trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^(?:\+?255|0)?[67][0-9]{8}$').hasMatch(compact)) return null;
    return '+255${compact.substring(compact.length - 9)}';
  }

  static String? validatePhoneNumber(String? value) =>
      normalizePhoneNumber(value) == null
      ? 'Enter a valid Tanzanian mobile number.'
      : null;
  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.trim().isEmpty ||
        password.length < 12 ||
        password.length > 72) {
      return 'Use between 12 and 72 characters.';
    }
    if (utf8.encode(password).length > 72) {
      return 'Password must not exceed 72 UTF-8 bytes.';
    }
    return null;
  }
}
