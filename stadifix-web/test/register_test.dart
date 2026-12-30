import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/authentication/data/repositories/auth_repository.dart';
import 'package:stadifix_web/features/authentication/domain/models/register_request.dart';
import 'package:stadifix_web/features/authentication/presentation/screens/register_screen.dart';

class FakeRegistrationRepository extends AuthRepository {
  RegisterRequest? submitted;
  @override
  Future<void> register(RegisterRequest request) async {
    submitted = request;
  }
}

void main() {
  test('Registration payload normalizes email and phone', () {
    const request = RegisterRequest(
      fullName: ' Jane Doe ',
      email: ' Jane@Example.com ',
      phoneNumber: '0712 345 678',
      password: 'a secure password',
      role: UserRole.provider,
    );
    expect(request.toJson(), {
      'fullName': 'Jane Doe',
      'email': 'jane@example.com',
      'phoneNumber': '+255712345678',
      'password': 'a secure password',
      'role': 'PROVIDER',
    });
    expect(
      RegisterRequest.normalizePhoneNumber('+255 712 345 678'),
      '+255712345678',
    );
    expect(RegisterRequest.normalizePhoneNumber('123'), isNull);
    expect(RegisterRequest.validatePassword('short'), isNotNull);
  });

  testWidgets(
    'Registration requires phone and submits real registration form',
    (tester) async {
      final repository = FakeRegistrationRepository();
      await tester.pumpWidget(
        MaterialApp(home: RegisterScreen(repository: repository)),
      );
      await tester.ensureVisible(find.text('Sign Up'));
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(repository.submitted, isNull);
      await tester.enterText(find.byType(TextFormField).at(0), 'Jane Doe');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'jane@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-phone')),
        '0712345678',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-password')),
        'a secure password',
      );
      await tester.enterText(
        find.byType(TextFormField).at(4),
        'a secure password',
      );
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.ensureVisible(find.text('Sign Up'));
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(repository.submitted?.toJson()['phoneNumber'], '+255712345678');
      expect(
        repository.submitted?.toJson().containsKey('confirmPassword'),
        isFalse,
      );
      expect(
        find.text(
          'Account created. Sign in to continue. Email and phone are not verified yet.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Registration is scrollable on a compact phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.3)),
            child: const RegisterScreen(),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Sign Up'));
    expect(find.text('Sign Up').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('All registration validators reject malformed inputs', () {
    expect(RegisterRequest.validateName('  A  '), isNotNull);
    expect(RegisterRequest.validateName('Jane\nDoe'), isNotNull);
    expect(RegisterRequest.validateName('Jane Doe'), isNull);
    for (final email in [
      '',
      'no-at-sign',
      'a@.com',
      'a..b@example.com',
      'a@example..com',
      'a@-example.com',
      'a b@example.com',
      'a:b@example.com',
    ]) {
      expect(
        RegisterRequest.validateRegistrationEmail(email),
        isNotNull,
        reason: email,
      );
    }
    expect(
      RegisterRequest.validateRegistrationEmail('Jane+work@example.com'),
      isNull,
    );
    for (final number in [
      '',
      '0712345678',
      '+255712345678',
      '512345678',
      '71234567',
      '7123456789',
      '71234567x',
    ]) {
      expect(
        RegisterRequest.validateNationalPhoneNumber(number),
        isNotNull,
        reason: number,
      );
    }
    expect(RegisterRequest.validateNationalPhoneNumber('712345678'), isNull);
    expect(RegisterRequest.validateNationalPhoneNumber('612345678'), isNull);
    expect(RegisterRequest.validatePassword('short'), isNotNull);
    expect(
      RegisterRequest.validatePassword(List.filled(40, 'é').join()),
      isNotNull,
    );
    expect(RegisterRequest.validatePassword('a secure password'), isNull);
    expect(
      RegisterRequest.validatePasswordConfirmation('', 'a secure password'),
      'Confirm your password.',
    );
    expect(
      RegisterRequest.validatePasswordConfirmation(
        'A secure password',
        'a secure password',
      ),
      'Passwords do not match.',
    );
    expect(
      RegisterRequest.validatePasswordConfirmation(
        'a secure password',
        'a secure password',
      ),
      isNull,
    );
  });

  testWidgets(
    'Fixed country code, phone validation, and confirmation block bad registration',
    (tester) async {
      final repository = FakeRegistrationRepository();
      await tester.pumpWidget(
        MaterialApp(home: RegisterScreen(repository: repository)),
      );
      final phone = find.byKey(const ValueKey('register-phone'));
      final password = find.byKey(const ValueKey('register-password'));
      final confirm = find.byType(TextFormField).at(4);
      final submit = find.text('Sign Up');

      expect(find.text('+255'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('register-name')),
        'Jane Doe',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-email')),
        'jane@example.com',
      );
      await tester.enterText(phone, '512345678');
      await tester.enterText(password, 'a secure password');
      await tester.enterText(confirm, 'wrong confirmation');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.submitted, isNull);
      expect(find.text('Enter 9 digits starting with 6 or 7.'), findsOneWidget);
      expect(find.text('Passwords do not match.'), findsOneWidget);

      // A valid international paste becomes national digits under the fixed prefix.
      await tester.enterText(phone, '+255 612 345 678');
      expect(tester.widget<TextFormField>(phone).controller!.text, '612345678');
      expect(find.text('+255'), findsOneWidget);
      await tester.enterText(confirm, '');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.submitted, isNull);
      expect(find.text('Confirm your password.'), findsOneWidget);

      await tester.enterText(confirm, 'a secure password');
      await tester.enterText(password, 'a new secure password');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.submitted, isNull);
      expect(find.text('Passwords do not match.'), findsOneWidget);

      await tester.enterText(confirm, 'a new secure password');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.submitted?.toJson()['phoneNumber'], '+255612345678');
      expect(
        repository.submitted?.toJson()['password'],
        'a new secure password',
      );
    },
  );
}
