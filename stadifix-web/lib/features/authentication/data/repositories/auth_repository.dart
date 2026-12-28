import '../../domain/models/register_request.dart';

class RegistrationException implements Exception {
  const RegistrationException(this.message);
  final String message;
}

/// Frontend-only registration preview.
///
/// Keep the repository boundary so a real API can be reconnected later.
class AuthRepository {
  const AuthRepository();

  Future<void> register(RegisterRequest request) async {
    // The form has already validated the input. Do not send or save credentials.
    // Completing this Future lets the registration UI show its preview state.
  }
}
