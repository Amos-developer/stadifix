import 'package:flutter/material.dart';

import 'features/onboarding/presentation/screens/splash_screen.dart';
import 'features/service_discovery/presentation/screens/home_screen.dart';
import 'shared/theme/app_theme.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'StadiFix',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const SplashScreen(),
    routes: {'/home': (_) => const HomeScreen()},
  );
}
