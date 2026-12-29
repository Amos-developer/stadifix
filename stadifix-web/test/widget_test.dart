import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/authentication/presentation/screens/login_screen.dart';
import 'package:stadifix_web/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:stadifix_web/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:stadifix_web/main.dart';

void main() {
  void phoneSize(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('Continue appears after the intro and goes directly to login', (
    tester,
  ) async {
    phoneSize(tester, const Size(390, 844));
    await tester.pumpWidget(const MyApp());

    expect(find.text('Continue with app'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Continue with app'), findsNothing);
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(FilledButton, 'Continue with app'),
      findsOneWidget,
    );
    expect(find.text('Get Started'), findsNothing);
    expect(find.text('Your Home\nOur Professionals'), findsNothing);
    expect(find.text('Sign In'), findsNothing);

    await tester.tap(find.text('Continue with app'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('Reduced motion shows Continue immediately on a small screen', (
    tester,
  ) async {
    phoneSize(tester, const Size(320, 568));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(1.3),
            ),
            child: const SplashScreen(),
          ),
        ),
      ),
    );
    expect(find.text('Continue with app'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue with app'));
    await tester.tap(find.text('Continue with app'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
