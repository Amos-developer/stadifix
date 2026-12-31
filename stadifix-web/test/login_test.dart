import 'dart:async';

import 'package:flutter/material.dart';
import 'package:stadifix_web/features/authentication/data/repositories/auth_repository.dart';
import 'package:stadifix_web/features/authentication/domain/models/auth_session.dart';

import 'support/fake_auth_repository.dart';

import 'package:stadifix_web/features/authentication/presentation/screens/authenticated_workspace.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/authentication/presentation/screens/login_screen.dart';
import 'package:stadifix_web/features/authentication/data/repositories/remembered_login_store.dart';
import 'package:stadifix_web/shared/theme/app_theme.dart';

class FakeRememberedLoginStore extends RememberedLoginStore {
  String? email;

  @override
  Future<String?> readEmail() async => email;

  @override
  Future<void> saveEmail(String? email) async {
    this.email = email?.trim();
  }
}

void main() {
  test('The app uses the shared StadiFix color scheme', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.onSurface, AppColors.navy);
    expect(theme.scaffoldBackgroundColor, AppColors.canvas);
  });

  testWidgets('Login cannot open workspace without credentials', (
    tester,
  ) async {
    final repository = FakeLoginRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          repository: repository,
          rememberedLogin: FakeRememberedLoginStore(),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(repository.attempts, 0);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.byType(AuthenticatedWorkspace), findsNothing);
  });

  testWidgets('Invalid backend credentials cannot open workspace', (
    tester,
  ) async {
    final repository = FakeLoginRepository(fail: true);
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          repository: repository,
          rememberedLogin: FakeRememberedLoginStore(),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'test@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'invalid',
    );
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(repository.attempts, 1);
    expect(find.byType(AuthenticatedWorkspace), findsNothing);
  });

  testWidgets('Login links to registration', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LoginScreen(rememberedLogin: FakeRememberedLoginStore()),
      ),
    );
    await tester.ensureVisible(find.text('Sign Up'));
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Password visibility toggles on the new login form', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LoginScreen(rememberedLogin: FakeRememberedLoginStore()),
      ),
    );
    final password = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(password).obscureText, isTrue);
  });

  testWidgets('Login remains usable on compact screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: LoginScreen(rememberedLogin: FakeRememberedLoginStore()),
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Sign In'));
    expect(find.text('Sign In').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Remember email is opt-in, restored, and cleared on opt-out', (
    tester,
  ) async {
    final store = FakeRememberedLoginStore();
    Future<void> showLogin() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LoginScreen(
            rememberedLogin: store,
            repository: FakeLoginRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showLogin();
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isFalse,
    );
    await tester.enterText(find.byType(TextField).first, 'amos@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'preview-password');
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(store.email, 'amos@example.com');

    await showLogin();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'amos@example.com',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'preview-password',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(store.email, isNull);
  });

  testWidgets('Social buttons explicitly indicate preview authentication', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: LoginScreen(rememberedLogin: FakeRememberedLoginStore()),
      ),
    );
    await tester.ensureVisible(find.text('Google'));
    await tester.tap(find.text('Google'));
    await tester.pumpAndSettle();
    expect(
      find.text('Google authentication is not connected yet.'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Apple'));
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(
      find.text('Apple authentication is not connected yet.'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets(
    'Password login disables social actions without changing their appearance',
    (tester) async {
      final repository = PendingLoginRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: LoginScreen(
            repository: repository,
            rememberedLogin: FakeRememberedLoginStore(),
          ),
        ),
      );
      final apple = find.byKey(const ValueKey('social-apple'));
      final google = find.byKey(const ValueKey('social-google'));
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'test@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'test-password',
      );
      final submit = find.byKey(const ValueKey('login-submit'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();

      expect(repository.attempts, 1);
      final appleButton = tester.widget<FilledButton>(apple);
      final googleButton = tester.widget<OutlinedButton>(google);
      expect(appleButton.onPressed, isNull);
      expect(googleButton.onPressed, isNull);
      expect(
        appleButton.style!.backgroundColor!.resolve({WidgetState.disabled}),
        AppColors.navy,
      );
      expect(
        appleButton.style!.foregroundColor!.resolve({WidgetState.disabled}),
        Colors.white,
      );
      expect(
        appleButton.style!.iconColor!.resolve({WidgetState.disabled}),
        Colors.white,
      );
      expect(
        googleButton.style!.backgroundColor!.resolve({WidgetState.disabled}),
        Colors.white,
      );
      expect(
        googleButton.style!.foregroundColor!.resolve({WidgetState.disabled}),
        AppColors.navy,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.text('Apple authentication is not connected yet.'),
        findsNothing,
      );
      expect(
        find.text('Google authentication is not connected yet.'),
        findsNothing,
      );

      repository.pending.completeError(
        const AuthException(
          'Invalid email or password, or your session has expired.',
          statusCode: 401,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(apple).onPressed, isNotNull);
      expect(tester.widget<OutlinedButton>(google).onPressed, isNotNull);
    },
  );

  testWidgets('Shows remaining attempts from the server before lockout', (
    tester,
  ) async {
    final repository = AttemptFeedbackRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          repository: repository,
          rememberedLogin: FakeRememberedLoginStore(),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'test@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'wrong',
    );
    final submit = find.byKey(const ValueKey('login-submit'));
    for (var remaining = 4; remaining >= 1; remaining--) {
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      final word = remaining == 1 ? 'attempt' : 'attempts';
      expect(
        find.text(
          'Incorrect username or password. $remaining $word left before a 5-minute wait.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    }
    expect(repository.attempts, 4);
  });

  testWidgets('Dismissing the compact dialog keeps the cooldown active', (
    tester,
  ) async {
    final repository = RateLimitedLoginRepository();
    var now = DateTime(2026, 12, 31);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          repository: repository,
          rememberedLogin: FakeRememberedLoginStore(),
          now: () => now,
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'test@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'wrong',
    );
    final submit = find.byKey(const ValueKey('login-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(Dialog))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byKey(const ValueKey('login-lockout')), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('server cooldown disables login, counts down, and unlocks', (
    tester,
  ) async {
    final repository = RateLimitedLoginRepository();
    var now = DateTime(2026, 12, 31);
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          repository: repository,
          rememberedLogin: FakeRememberedLoginStore(),
          now: () => now,
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'test@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'wrong',
    );
    final submit = find.byKey(const ValueKey('login-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(repository.attempts, 1);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Too many wrong attempts'), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.byType(AuthenticatedWorkspace), findsNothing);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('4:59'), findsOneWidget);

    now = now.add(const Duration(seconds: 299));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byKey(const ValueKey('login-lockout')), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class RateLimitedLoginRepository extends AuthRepository {
  int attempts = 0;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    attempts++;
    throw const AuthException(
      'Too many attempts. Please try again later.',
      statusCode: 429,
      retryAfterSeconds: 300,
    );
  }
}

class PendingLoginRepository extends AuthRepository {
  final pending = Completer<AuthSession>();
  int attempts = 0;

  @override
  Future<AuthSession> login({required String email, required String password}) {
    attempts++;
    return pending.future;
  }
}

class AttemptFeedbackRepository extends AuthRepository {
  int attempts = 0;

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    attempts++;
    throw AuthException(
      'Incorrect username or password.',
      statusCode: 401,
      attemptsRemaining: 5 - attempts,
    );
  }
}
