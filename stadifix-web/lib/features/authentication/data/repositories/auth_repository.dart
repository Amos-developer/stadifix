import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/auth_session.dart';
import '../../domain/models/register_request.dart';

class AuthException implements Exception {
  const AuthException(
    this.message, {
    this.statusCode,
    this.retryAfterSeconds,
    this.attemptsRemaining,
  });
  final String message;
  final int? statusCode;
  final int? retryAfterSeconds;
  final int? attemptsRemaining;
}

/// Only authentication uses the API for this phase; other features stay local.
/// A client can be injected for deterministic tests, without real requests.
class AuthRepository {
  const AuthRepository({this._client, this._baseUrl});
  final http.Client? _client;
  final String? _baseUrl;

  Uri _uri(String path) {
    const configured = String.fromEnvironment('STADIFIX_API_BASE_URL');
    final fallback = kDebugMode
        ? (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? 'http://10.0.2.2:8082'
              : 'http://127.0.0.1:8082')
        : '';
    final base = _baseUrl ?? (configured.isNotEmpty ? configured : fallback);
    final uri = Uri.tryParse(base);
    final developmentHost =
        uri != null &&
        ['localhost', '127.0.0.1', '10.0.2.2', '::1'].contains(uri.host);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' &&
            !(kDebugMode && developmentHost && uri.scheme == 'http'))) {
      throw const AuthException('Configure a valid secure API URL.');
    }
    return uri.replace(
      path: '${uri.path.replaceFirst(RegExp(r'/+$'), '')}$path',
    );
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, String>? json,
    String? token,
  }) async {
    final request = http.Request(method, _uri(path))..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (json != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(json);
    }
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final client = _client ?? http.Client();
    try {
      return await (() async => http.Response.fromStream(
        await client.send(request),
      ))().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('The server took too long. Please try again.');
    } on http.ClientException {
      throw const AuthException(
        'Cannot connect to the server. Check your connection.',
      );
    } finally {
      if (_client == null) client.close();
    }
  }

  Map<String, dynamic> _object(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
    } on FormatException {
      // Never show arbitrary server response text or credentials.
    }
    throw const AuthException('Unexpected response from the server.');
  }

  int _loginRetryAfter(http.Response response) {
    // Flutter web may not be allowed to read Retry-After across origins.
    final header = int.tryParse(response.headers['retry-after'] ?? '');
    if (header != null && header > 0 && header <= 86400) return header;
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final seconds = body['retryAfterSeconds'];
        if (seconds is int && seconds > 0 && seconds <= 86400) return seconds;
      }
    } on FormatException {
      // A gateway may return a non-JSON 429. Use the configured cooldown.
    }
    return 300;
  }

  int? _loginAttemptsRemaining(http.Response response) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final remaining = body['attemptsRemaining'];
        if (remaining is int && remaining >= 1 && remaining <= 4) {
          return remaining;
        }
      }
    } on FormatException {
      // Old servers or gateways may not return counter metadata.
    }
    return null;
  }

  Never _fail(
    http.Response response, {
    bool registering = false,
    bool signingIn = false,
  }) {
    final status = response.statusCode;
    final message = switch (status) {
      400 =>
        registering
            ? 'Check your registration details and phone number.'
            : 'Check your email and password.',
      401 =>
        signingIn
            ? 'Incorrect username or password.'
            : 'Invalid email or password, or your session has expired.',
      403 => 'Your account is not authorized for this action.',
      409 => 'Email or phone number is already registered.',
      429 => 'Too many attempts. Please try again later.',
      _ => 'The server could not complete your request. Please try again.',
    };
    throw AuthException(
      message,
      statusCode: status,
      retryAfterSeconds: signingIn && status == 429
          ? _loginRetryAfter(response)
          : null,
      attemptsRemaining: signingIn && status == 401
          ? _loginAttemptsRemaining(response)
          : null,
    );
  }

  Future<void> register(RegisterRequest request) async {
    final response = await _request(
      'POST',
      '/api/v1/auth/register',
      json: request.toJson(),
    );
    if (response.statusCode != 201) _fail(response, registering: true);
  }

  Future<AuthenticatedUser> currentUser(String accessToken) async {
    final response = await _request(
      'GET',
      '/api/v1/users/me',
      token: accessToken,
    );
    if (response.statusCode != 200) _fail(response);
    try {
      return AuthenticatedUser.fromJson(_object(response));
    } on FormatException {
      throw const AuthException('Unexpected response from the server.');
    }
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    // Use a conservative expiry measured from the start of the login request.
    final startedAt = DateTime.now();
    final response = await _request(
      'POST',
      '/api/v1/auth/login',
      json: {'email': email.trim().toLowerCase(), 'password': password},
    );
    if (response.statusCode != 200) _fail(response, signingIn: true);
    final json = _object(response);
    final token = json['accessToken'];
    final expires = json['expiresInSeconds'];
    if (token is! String ||
        token.isEmpty ||
        json['tokenType'] != 'Bearer' ||
        expires is! int ||
        expires <= 0 ||
        expires > 86400) {
      throw const AuthException('Unexpected response from the server.');
    }
    final user = await currentUser(token);
    final session = AuthSession(
      accessToken: token,
      expiresAt: startedAt.add(Duration(seconds: expires)),
      user: user,
    );
    if (!session.isActive) {
      throw const AuthException(
        'Your session has expired. Please sign in again.',
      );
    }
    return session;
  }
}
