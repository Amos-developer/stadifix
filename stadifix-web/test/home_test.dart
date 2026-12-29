import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/service_discovery/presentation/screens/home_screen.dart';
import 'package:stadifix_web/features/service_discovery/presentation/widgets/dashboard_navigation.dart';
import 'package:stadifix_web/features/service_discovery/presentation/widgets/service_carousel.dart';

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Finder tab(String name) => find.byKey(ValueKey('dashboard-tab-$name'));

  testWidgets('Home has a fixed location header, carousel and five tabs', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Your Location'), findsOneWidget);
    expect(find.text('Nairobi'), findsWidgets);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    expect(find.byKey(const ValueKey('service-carousel')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Categories'), findsOneWidget);

    final headerPosition = tester.getTopLeft(find.text('Your Location'));
    final footerPosition = tester.getTopLeft(find.byType(DashboardNavigation));
    await tester.scrollUntilVisible(
      find.text('James Mwangi'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.getTopLeft(find.text('Your Location')), headerPosition);
    expect(tester.getTopLeft(find.byType(DashboardNavigation)), footerPosition);
    await tester.ensureVisible(find.byTooltip('Save James Mwangi'));
    await tester.tap(find.byTooltip('Save James Mwangi'));
    await tester.pumpAndSettle();
    await tester.tap(tab('saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved professionals'), findsOneWidget);
    expect(find.text('James Mwangi'), findsOneWidget);
    await tester.tap(find.text('James Mwangi'));
    await tester.pumpAndSettle();
    expect(find.text('Professional Profile'), findsOneWidget);
    expect(find.text('Your Location'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(find.text('Book Now'));
    await tester.pumpAndSettle();
    expect(find.text('Book Service'), findsOneWidget);
    expect(find.text('Your Location'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(tab('bookings'));
    await tester.pumpAndSettle();
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(tab('saved'));
    await tester.pumpAndSettle();
    expect(find.text('Book Service'), findsOneWidget);
  });

  testWidgets('Explore keeps search and Profile links to login', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(tab('explore'));
    await tester.pumpAndSettle();
    expect(find.text('Service Professionals'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'James');
    await tester.pumpAndSettle();
    expect(find.text('James Mwangi'), findsOneWidget);
    expect(find.text('David Otieno'), findsNothing);

    await tester.tap(tab('profile'));
    await tester.pumpAndSettle();
    expect(
      find.text('Welcome to StadiFix. Sign in to manage your account.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsNothing);
  });

  testWidgets('Changing the selected city updates the fixed header', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byTooltip('Change location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mombasa'));
    await tester.pumpAndSettle();
    expect(find.text('Mombasa'), findsOneWidget);
    await tester.tap(tab('explore'));
    await tester.pumpAndSettle();
    expect(find.textContaining('professionals in Mombasa'), findsOneWidget);
  });

  testWidgets('Each of the eight slideshow images and actions works', (
    tester,
  ) async {
    phone(tester);
    final selected = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ServiceCarousel(
            autoPlay: false,
            onServiceSelected: selected.add,
          ),
        ),
      ),
    );
    expect(ServiceCarousel.slides.length, 8);
    for (var index = 0; index < ServiceCarousel.slides.length; index++) {
      final slide = ServiceCarousel.slides[index];
      await tester.tap(find.byKey(ValueKey('carousel-indicator-$index')));
      await tester.pumpAndSettle();
      expect(find.text(slide.title), findsWidgets);
      await tester.tap(
        find.byKey(ValueKey('carousel-cta-${slide.image}')).hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(selected.last, slide.category);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Premium layout works on a compact phone with larger text', (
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
    await tester.pumpAndSettle();
    expect(find.text('Your Location'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Categories'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Categories').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
