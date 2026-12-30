import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';

import '../../../booking/presentation/screens/my_bookings_screen.dart';
import '../../../booking/data/booking_history.dart';
import '../../../notifications/data/notification_inbox.dart';
import '../../../messaging/data/messaging_store.dart';
import '../../../messaging/presentation/messaging_scope.dart';
import '../../../messaging/presentation/screens/conversations_screen.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../profile/data/account_store.dart';
import '../../../reviews/data/review_store.dart';
import '../../../reviews/presentation/review_scope.dart';

import '../../../authentication/presentation/screens/login_screen.dart';
import '../../data/demo_professionals.dart';
import '../../data/services/device_location_service.dart';
import '../../domain/models/service_location.dart';
import '../widgets/location_picker.dart';
import '../../domain/models/professional.dart';
import '../widgets/home_header.dart';
import '../widgets/dashboard_navigation.dart';
import '../widgets/service_carousel.dart';
import 'provider_list_screen.dart';
import 'provider_profile_screen.dart';
import 'saved_professionals_screen.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../payments/data/payment_store.dart';
import '../../../payments/presentation/payment_scope.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.locationService = const DeviceLocationService(),
    this.initialEmail = '',
    this.initialName = '',
    this.initialPhone = '',
    this.onSessionLogout,
  });

  final LocationService locationService;
  final String initialEmail, initialName, initialPhone;
  final VoidCallback? onSessionLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const _blue = AppColors.primary;
  static const _categories = [
    (name: 'Plumbing', icon: Icons.plumbing_rounded, color: Color(0xFF0877EE)),
    (
      name: 'Electrical',
      icon: Icons.lightbulb_rounded,
      color: Color(0xFFFFB514),
    ),
    (
      name: 'Cleaning',
      icon: Icons.cleaning_services_rounded,
      color: Color(0xFF1389F8),
    ),
    (
      name: 'Painting',
      icon: Icons.format_paint_rounded,
      color: Color(0xFFFF8A36),
    ),
    (name: 'Carpentry', icon: Icons.handyman_rounded, color: Color(0xFFEF7540)),
    (
      name: 'Appliance Repair',
      icon: Icons.local_laundry_service_rounded,
      color: Color(0xFF398AFF),
    ),
    (name: 'Gardening', icon: Icons.yard_rounded, color: Color(0xFF35AE82)),
    (name: 'More', icon: Icons.more_horiz_rounded, color: Color(0xFF233C68)),
  ];

  final _favorites = <String>{};
  late final NotificationInbox _notificationInbox;
  late final MessagingStore _messaging;
  late final AccountStore _account;
  late final ReviewStore _reviews;
  late final PaymentStore _payments;
  ServiceLocation _location = const ServiceLocation();
  LocationStatus _locationStatus = LocationStatus.detecting;
  bool _detecting = false;
  bool _manualLocation = false;
  Timer? _locationRefresh;
  String get _city => _location.displayName;

  @override
  void initState() {
    super.initState();
    _notificationInbox = NotificationInbox(history: BookingHistory.instance);
    _messaging = MessagingStore(inbox: _notificationInbox);
    _account = AccountStore(
      initialEmail: widget.initialEmail,
      initialName: widget.initialName,
      initialPhone: widget.initialPhone,
    );
    _reviews = ReviewStore(history: BookingHistory.instance);
    _payments = PaymentStore(history: BookingHistory.instance);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _detectLocation(requestPermission: true);
    });
    // Refresh only while Home is visible and automatic location is enabled.
    _locationRefresh = Timer.periodic(const Duration(minutes: 3), (_) {
      if (mounted &&
          !_manualLocation &&
          _tab == 0 &&
          (ModalRoute.of(context)?.isCurrent ?? false) &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          !(_navigators[0].currentState?.canPop() ?? false)) {
        _detectLocation(requestPermission: false);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        !_manualLocation &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      _detectLocation(requestPermission: false);
    }
  }

  @override
  void dispose() {
    _locationRefresh?.cancel();
    _messaging.dispose();
    _account.dispose();
    _reviews.dispose();
    _payments.dispose();
    _notificationInbox.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _detectLocation({required bool requestPermission}) async {
    if (_detecting || _manualLocation) return;
    _detecting = true;
    setState(() => _locationStatus = LocationStatus.detecting);
    LocationResult result;
    try {
      result = await widget.locationService.detect(
        requestPermission: requestPermission,
      );
    } catch (_) {
      result = const LocationResult(LocationStatus.unavailable);
    }
    _detecting = false;
    if (!mounted || _manualLocation) return;
    setState(() {
      _locationStatus = result.status;
      _location = result.location ?? const ServiceLocation();
    });
    // Existing booking/detail routes retain their original location snapshot;
    // newly opened routes and future backend queries use the new service area.
  }

  Future<void> _showLocationOptions() async {
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LocalizedText('Select service location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LocalizedText(
              _location.displayName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            LocalizedText(locationStatusMessage(_locationStatus)),
            if (_locationStatus == LocationStatus.detected)
              const LocalizedText('Location details may be approximate.'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, 'automatic'),
              icon: const Icon(Icons.my_location_rounded),
              label: const LocalizedText('Use my current location'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, 'manual'),
              icon: const Icon(Icons.edit_location_alt_outlined),
              label: const LocalizedText('Select location manually'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const LocalizedText('Close'),
          ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'automatic') {
      _manualLocation = false;
      await _detectLocation(requestPermission: true);
      return;
    }
    final location = await showDialog<ServiceLocation>(
      context: context,
      builder: (_) => LocationPicker(initial: _location),
    );
    if (mounted && location != null) await _changeLocation(location);
  }

  int _tab = 0;
  final _navigators = List.generate(5, (_) => GlobalKey<NavigatorState>());

  NavigatorState get _activeNavigator => _navigators[_tab].currentState!;

  void _selectTab(int index) {
    if (index == _tab) {
      _activeNavigator.popUntil((route) => route.isFirst);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = index);
  }

  Future<void> _changeLocation(ServiceLocation location) async {
    if (_navigators.any((key) => key.currentState?.canPop() ?? false)) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const LocalizedText('Change service location?'),
          content: const LocalizedText(
            'Open service pages will return to their start. Any unfinished booking draft may be lost. Saved bookings are kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const LocalizedText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const LocalizedText('Change location'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    for (final key in _navigators) {
      key.currentState?.popUntil((route) => route.isFirst);
    }
    setState(() {
      _manualLocation = true;
      _location = location;
      _locationStatus = LocationStatus.manual;
    });
  }

  List<Professional> get _professionals => demoProfessionals;

  Future<void> _showProfessional(Professional professional) async {
    await _activeNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ProviderProfileScreen(
          professional: professional,
          city: _city,
          favorites: _favorites,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openProviders([String? category]) async {
    await _activeNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ProviderListScreen(
          category: category,
          city: _city,
          serviceLocation: _location,
          favorites: _favorites,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _showCategories() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LocalizedText(
                    'All Services',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  for (final category in _categories.where(
                    (item) => item.name != 'More',
                  ))
                    ListTile(
                      leading: Icon(category.icon, color: category.color),
                      title: LocalizedText(category.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pop(context);
                        _openProviders(category.name);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title, VoidCallback onSeeAll) => Row(
    children: [
      Expanded(
        child: LocalizedText(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
      ),
      TextButton(
        onPressed: onSeeAll,
        child: const LocalizedText(
          'See All',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );

  Widget _professionalCard(Professional professional) {
    final favorite = _favorites.contains(professional.favoriteKey);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: Color(0xFFF0F2F6)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: SizedBox(
            width: 58,
            height: 64,
            child: professional.name == 'James Mwangi'
                ? Image.asset(
                    'assets/images/home_professional.png',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.8, -0.6),
                  )
                : ColoredBox(
                    color: AppColors.softBlue,
                    child: Center(
                      child: LocalizedText(
                        professional.name
                            .split(' ')
                            .map((part) => part[0])
                            .join(),
                        style: const TextStyle(
                          color: _blue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        title: LocalizedText(
          professional.name,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText(
              professional.service,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: '★ ',
                    style: TextStyle(color: Color(0xFFFFB514), fontSize: 17),
                  ),
                  TextSpan(
                    text: '${professional.rating} ',
                    style: const TextStyle(
                      color: Color(0xFF24324A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: '(${professional.reviews} reviews)',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: favorite
              ? 'Remove ${professional.name} from favorites'
              : 'Save ${professional.name}',
          onPressed: () => setState(() {
            if (favorite) {
              _favorites.remove(professional.favoriteKey);
            } else {
              _favorites.add(professional.favoriteKey);
            }
          }),
          icon: Icon(
            favorite ? Icons.favorite : Icons.favorite_border,
            color: favorite ? _blue : const Color(0xFFB8C1CF),
            size: 22,
          ),
        ),
        onTap: () => _showProfessional(professional),
      ),
    );
  }

  Widget _home() => ListView(
    key: const PageStorageKey('home-scroll'),
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
    children: [
      ServiceCarousel(onServiceSelected: _openProviders),
      _sectionTitle('Categories', _showCategories),
      LayoutBuilder(
        builder: (context, constraints) {
          final labelSize = MediaQuery.textScalerOf(context).scale(12);
          final columns = labelSize > 20
              ? 2
              : (constraints.maxWidth < 330 || labelSize > 15 ? 3 : 4);
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: 80 + labelSize * 2.2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final category = _categories[index];
              return InkWell(
                borderRadius: BorderRadius.circular(AppRadii.control),
                onTap: () {
                  if (category.name == 'More') {
                    _showCategories();
                  } else {
                    _openProviders(category.name);
                  }
                },
                child: Column(
                  children: [
                    Container(
                      height: 60,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadii.card),
                        border: Border.all(color: const Color(0xFFE5EAF2)),
                      ),
                      child: Icon(
                        category.icon,
                        color: category.color,
                        size: 31,
                      ),
                    ),
                    const SizedBox(height: 7),
                    LocalizedText(
                      category.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      const SizedBox(height: 10),
      _sectionTitle('Top Rated Professionals', () => _openProviders()),
      ..._professionals.map(_professionalCard),
      const LocalizedText(
        'Sample profiles only. Local professionals will be retrieved when the backend is connected.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: AppColors.muted),
      ),
    ],
  );

  Widget _savedPage() => SavedProfessionalsScreen(
    professionals: _professionals
        .where((professional) => _favorites.contains(professional.favoriteKey))
        .toList(),
    onBack: () => _selectTab(0),
    onExplore: () => _openDashboardDestination(1),
    onOpen: _showProfessional,
    onRemove: (professional) =>
        setState(() => _favorites.remove(professional.favoriteKey)),
  );

  void _openDashboardDestination(int index) {
    _navigators[index].currentState?.popUntil((route) => route.isFirst);
    _selectTab(index);
  }

  void _openNotifications() {
    _activeNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          inbox: _notificationInbox,
          history: BookingHistory.instance,
        ),
      ),
    );
  }

  void _openMessages() {
    _activeNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationsScreen(store: _messaging),
      ),
    );
  }

  void _logout() {
    if (widget.onSessionLogout case final logout?) {
      logout();
      return;
    }
    // End the local dashboard session without leaving it on the back stack.
    // The login screen still honors the user's remember-email preference.
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _profilePage() => ProfileScreen(
    account: _account,
    connectedAccount: widget.onSessionLogout != null,
    location: _location,
    history: BookingHistory.instance,
    savedCount: _favorites.length,
    serviceLocation: _location.hasArea
        ? _location.displayName
        : 'Tap to select your region',
    onBack: () => _selectTab(0),
    onBookings: () => _openDashboardDestination(2),
    onSaved: () => _openDashboardDestination(3),
    onLocation: _showLocationOptions,
    onNotifications: _openNotifications,
    onMessages: _openMessages,
    onLogout: _logout,
  );

  Widget _tabContent(int index) => switch (index) {
    0 => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: _notificationInbox,
          builder: (context, _) => HomeHeader(
            location: _location,
            status: _locationStatus,
            onLocation: _showLocationOptions,
            onNotifications: _openNotifications,
            unreadCount: _notificationInbox.unreadCount,
          ),
        ),
        Expanded(child: _home()),
      ],
    ),
    1 => ProviderListScreen(
      pageTitle: 'Explore',
      city: _city,
      serviceLocation: _location,
      favorites: _favorites,
      onBack: () => _selectTab(0),
    ),
    2 => MyBookingsScreen(onBack: () => _selectTab(0)),
    3 => _savedPage(),
    _ => _profilePage(),
  };

  Widget _tabNavigator(int index) => TickerMode(
    enabled: index == _tab,
    child: NavigatorPopHandler<Object?>(
      enabled: index == _tab,
      onPopWithResult: (result) => _navigators[index].currentState?.pop(result),
      child: Navigator(
        key: _navigators[index],
        pages: [
          MaterialPage<void>(
            key: ValueKey('dashboard-root-$index'),
            child: Material(color: AppColors.canvas, child: _tabContent(index)),
          ),
        ],
        onDidRemovePage: (_) {},
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PaymentScope(
    store: _payments,
    child: ReviewScope(
      store: _reviews,
      child: MessagingScope(
        store: _messaging,
        child: Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: IndexedStack(
                  index: _tab,
                  children: [
                    for (var index = 0; index < 5; index++)
                      _tabNavigator(index),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: DashboardNavigation(
            selectedIndex: _tab,
            onSelected: _selectTab,
          ),
        ),
      ),
    ),
  );
}
