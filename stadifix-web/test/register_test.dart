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
        find.byType(TextFormField).at(3),
        'a secure password',
      );
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.ensureVisible(find.text('Sign Up'));
      await tester.tap(find.text('Sign Up'));
      await tester.pumpAndSettle();
      expect(repository.submitted?.toJson()['phoneNumber'], '+255712345678');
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
}
