import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/service_discovery/presentation/screens/home_screen.dart';
import 'package:stadifix_web/features/service_discovery/presentation/widgets/home_header.dart';

void main() {
  testWidgets('Home filters sample professionals and saves favorites', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    expect(find.text('Nairobi'), findsWidgets);
    expect(find.text('Categories'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'James');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('James Mwangi'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('James Mwangi'), findsOneWidget);
    expect(find.text('David Otieno'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Save James Mwangi'));
    await tester.tap(find.byTooltip('Save James Mwangi'));
    await tester.pump();
    expect(
      find.byTooltip('Remove James Mwangi from favorites'),
      findsOneWidget,
    );
    await tester.tap(find.text('James Mwangi'));
    await tester.pumpAndSettle();
    expect(find.text('Professional Profile'), findsOneWidget);
  });

  testWidgets('Home navigation exposes guest profile', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Welcome to StadiFix. Sign in to manage your account.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('Home header selects a demo city and opens notifications', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    expect(find.text('Hello,'), findsOneWidget);
    expect(find.text('Your Location'), findsOneWidget);

    await tester.tap(find.byTooltip('Change location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mombasa'));
    await tester.pumpAndSettle();
    expect(find.text('Mombasa'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('You have no notifications yet.'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Your Location'), findsOneWidget);
  });

  testWidgets('Greeting changes based on the device time', (tester) async {
    for (final (hour, greeting) in [
      (8, 'Good Morning!'),
      (12, 'Good Afternoon!'),
      (19, 'Good Evening!'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeHeader(
              time: DateTime(2026, 12, 29, hour),
              city: 'Nairobi',
              cities: const ['Nairobi', 'Mombasa', 'Kisumu'],
              onCityChanged: (_) {},
              onNotifications: () {},
            ),
          ),
        ),
      );
      expect(find.text(greeting), findsOneWidget);
    }
  });

  testWidgets('Compact home remains scrollable with larger text', (
    tester,
  ) async {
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
            child: const HomeScreen(),
          ),
        ),
      ),
    );
    expect(find.text('Your Location'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Categories'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Categories').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
