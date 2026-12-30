import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stadifix_web/features/service_discovery/data/demo_professionals.dart';
import 'package:stadifix_web/features/service_discovery/presentation/screens/saved_professionals_screen.dart';
import 'package:stadifix_web/features/booking/data/booking_history.dart';
import 'package:stadifix_web/features/service_discovery/presentation/screens/home_screen.dart';
import 'package:stadifix_web/features/service_discovery/domain/models/service_location.dart';
import 'package:stadifix_web/features/service_discovery/presentation/widgets/dashboard_navigation.dart';
import 'package:stadifix_web/features/service_discovery/presentation/widgets/service_carousel.dart';
import 'package:stadifix_web/shared/widgets/app_page_header.dart';

class FakeLocationService implements LocationService {
  const FakeLocationService();
  @override
  Future<LocationResult> detect({required bool requestPermission}) async =>
      const LocationResult(
        LocationStatus.detected,
        location: ServiceLocation(
          region: 'Dar es Salaam',
          district: 'Kinondoni',
          area: 'Mbezi',
        ),
      );
}

class DeniedLocationService implements LocationService {
  const DeniedLocationService();
  @override
  Future<LocationResult> detect({required bool requestPermission}) async =>
      const LocationResult(LocationStatus.permissionDenied);
}

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Finder tab(String name) => find.byKey(ValueKey('dashboard-tab-$name'));

  testWidgets(
    'Account editor updates the profile and keeps dashboard navigation',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(
            locationService: FakeLocationService(),
            initialEmail: 'preview@example.com',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      expect(find.text('preview@example.com'), findsOneWidget);
      final profileList = find.descendant(
        of: find.byKey(const PageStorageKey('profile-scroll')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Edit profile'),
        160,
        scrollable: profileList,
      );
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardNavigation), findsOneWidget);
      expect(find.byType(AppPageHeader), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('account-name')),
        'Amos Developer',
      );
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const PageStorageKey('profile-scroll')),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
      expect(find.text('Amos Developer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Profile opens My reviews within the fixed dashboard footer', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(locationService: FakeLocationService()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(tab('profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('My reviews'),
      160,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('profile-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('My reviews'));
    await tester.pumpAndSettle();
    expect(find.text('My reviews'), findsOneWidget);
    expect(find.byKey(const ValueKey('reviews-to-review')), findsOneWidget);
    expect(find.byKey(const ValueKey('reviews-submitted')), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home has a fixed location header, carousel and five tabs', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(locationService: FakeLocationService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Your Location'), findsOneWidget);
    expect(find.text('Tanzania'), findsWidgets);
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
    await tester.tap(tab('profile'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('profile-saved-count')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await tester.tap(tab('saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved professionals'), findsOneWidget);
    expect(find.text('James Mwangi'), findsOneWidget);
    await tester.tap(find.text('James Mwangi'));
    await tester.pumpAndSettle();
    expect(find.text('Professional Profile'), findsOneWidget);
    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.text('Your Location'), findsNothing);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(find.text('Book Now'));
    await tester.pumpAndSettle();
    expect(find.text('Book Service'), findsOneWidget);
    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.text('Your Location'), findsNothing);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(tab('bookings'));
    await tester.pumpAndSettle();
    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.tap(tab('saved'));
    await tester.pumpAndSettle();
    expect(find.text('Book Service'), findsOneWidget);
  });

  testWidgets(
    'Explore keeps search and Profile shows quick access and logs out',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(locationService: FakeLocationService()),
        ),
      );
      await tester.tap(tab('explore'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AppPageHeader),
          matching: find.text('Explore'),
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'James');
      await tester.pumpAndSettle();
      expect(find.text('James Mwangi'), findsOneWidget);
      expect(find.text('David Otieno'), findsNothing);

      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to StadiFix'), findsOneWidget);
      expect(find.text('Preview account'), findsOneWidget);
      expect(find.text('Quick Access'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('profile-bookings-count')),
          matching: find.text('${BookingHistory.instance.entries.length}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('profile-saved-count')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('My Bookings'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardNavigation), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardNavigation), findsOneWidget);
      expect(find.text('Saved professionals'), findsOneWidget);
      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Service location'));
      await tester.pumpAndSettle();
      expect(find.text('Select service location'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      final headerPosition = tester.getTopLeft(find.byType(AppPageHeader));
      final footerPosition = tester.getTopLeft(
        find.byType(DashboardNavigation),
      );
      final logout = find.byKey(const ValueKey('profile-logout'));
      await tester.scrollUntilVisible(
        logout,
        160,
        scrollable: find.descendant(
          of: find.byKey(const PageStorageKey('profile-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.getTopLeft(find.byType(AppPageHeader)), headerPosition);
      expect(
        tester.getTopLeft(find.byType(DashboardNavigation)),
        footerPosition,
      );
      await tester.tap(logout);
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardNavigation), findsOneWidget);
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.byType(DashboardNavigation), findsNothing);
    },
  );

  testWidgets(
    'Saved separates same-name profiles and restores the empty state',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(locationService: FakeLocationService()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(tab('saved'));
      await tester.pumpAndSettle();
      expect(find.text('No saved professionals yet'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('saved-empty-explore')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Grace Wanjiku');
      await tester.pumpAndSettle();
      final save = find.byTooltip('Save Grace Wanjiku').first;
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.tap(tab('saved'));
      await tester.pumpAndSettle();
      expect(find.text('1 saved professional'), findsOneWidget);
      expect(find.text('Grace Wanjiku'), findsOneWidget);
      expect(find.byType(AppPageHeader), findsOneWidget);
      expect(find.byType(DashboardNavigation), findsOneWidget);
      await tester.tap(find.byTooltip('Remove from saved: Grace Wanjiku'));
      await tester.pumpAndSettle();
      expect(find.text('No saved professionals yet'), findsOneWidget);
      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('profile-saved-count')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('Saved cards support a narrow phone with larger text', (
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
            child: SavedProfessionalsScreen(
              professionals: demoProfessionals.take(3).toList(),
              onBack: () {},
              onExplore: () {},
              onOpen: (_) {},
              onRemove: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 saved professionals'), findsOneWidget);
    expect(find.text('Grace Wanjiku'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Profile Messages opens the conversation list and chat with fixed footer',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(locationService: FakeLocationService()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(tab('profile'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Messages'),
        160,
        scrollable: find.descendant(
          of: find.byKey(const PageStorageKey('profile-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('Messages'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('conversation-search')), findsOneWidget);
      expect(find.byType(DashboardNavigation), findsOneWidget);
      await tester.tap(find.text('James Mwangi'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('chat-message-input')), findsOneWidget);
      expect(find.byType(DashboardNavigation), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('chat-message-input')),
        'Local test message',
      );
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();
      expect(find.text('Local test message'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Local test message'), findsOneWidget);
    },
  );

  testWidgets('Detected service area reaches the provider preview', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(locationService: FakeLocationService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dar es Salaam, Kinondoni (Mbezi)'), findsOneWidget);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    expect(find.byKey(const ValueKey('inbox-mark-all-read')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('inbox-mark-all-read')));
    await tester.pumpAndSettle();
    expect(find.text('0 unread updates'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(tab('explore'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Dar es Salaam, Kinondoni (Mbezi)'),
      findsWidgets,
    );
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
            child: const HomeScreen(locationService: FakeLocationService()),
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
    await tester.tap(tab('profile'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to StadiFix'), findsOneWidget);
    expect(find.byType(DashboardNavigation), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('profile-logout')),
      150,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('profile-scroll')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(
      find.byKey(const ValueKey('profile-logout')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Only Home has location; other tabs have centered titles and Back',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(locationService: FakeLocationService()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your Location'), findsOneWidget);
      expect(find.byType(AppPageHeader), findsNothing);
      for (final (destination, title) in [
        ('explore', 'Explore'),
        ('bookings', 'My Bookings'),
        ('saved', 'Saved professionals'),
        ('profile', 'Profile'),
      ]) {
        await tester.tap(tab(destination));
        await tester.pumpAndSettle();
        final header = find.byType(AppPageHeader);
        final titleFinder = find.descendant(
          of: header,
          matching: find.text(title),
        );
        expect(header, findsOneWidget);
        expect(titleFinder, findsOneWidget);
        expect(find.text('Your Location'), findsNothing);
        expect(find.byType(DashboardNavigation), findsOneWidget);
        expect(
          tester.getCenter(titleFinder).dx,
          closeTo(tester.getCenter(header).dx, 1.0),
        );
        final back = find.descendant(
          of: header,
          matching: find.byTooltip('Back'),
        );
        expect(back, findsOneWidget);
        expect(
          tester.getCenter(back).dx,
          lessThan(tester.getCenter(header).dx),
        );
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.text('Your Location'), findsOneWidget);
        expect(find.byType(AppPageHeader), findsNothing);
      }
    },
  );

  testWidgets(
    'Shared title bar keeps two detail actions without shifting the title',
    (tester) async {
      phone(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppPageHeader(
              title: 'Professional Profile',
              onBack: () {},
              actions: [
                IconButton(
                  tooltip: 'Save',
                  onPressed: () {},
                  icon: const Icon(Icons.favorite_border),
                ),
                IconButton(
                  tooltip: 'Share',
                  onPressed: () {},
                  icon: const Icon(Icons.share),
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Save'), findsOneWidget);
      expect(find.byTooltip('Share'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Professional Profile')).dx,
        closeTo(tester.getCenter(find.byType(AppPageHeader)).dx, 1.0),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Denied location allows manual Tanzania region and district', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(locationService: DeniedLocationService()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tap to select your region'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('service-location-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Location permission is needed to detect your area.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Select location manually'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodoma').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Dodoma City');
    await tester.enterText(find.byType(TextFormField).last, 'Kikuyu');
    await tester.tap(find.text('Save location'));
    await tester.pumpAndSettle();
    expect(find.text('Dodoma, Dodoma City (Kikuyu)'), findsOneWidget);
  });
}
