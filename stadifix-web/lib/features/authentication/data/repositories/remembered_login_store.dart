import 'package:shared_preferences/shared_preferences.dart';

/// Stores only an opted-in email, never the password or an authenticated session.
class RememberedLoginStore {
  const RememberedLoginStore();

  static const _emailKey = 'stadifix.remembered_email';

  Future<String?> readEmail() => SharedPreferencesAsync().getString(_emailKey);

  Future<void> saveEmail(String? email) async {
    final preferences = SharedPreferencesAsync();
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await preferences.remove(_emailKey);
    } else {
      await preferences.setString(_emailKey, trimmed);
    }
  }
}
