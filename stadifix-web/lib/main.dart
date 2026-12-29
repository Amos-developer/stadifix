import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'features/onboarding/presentation/screens/splash_screen.dart';
import 'features/service_discovery/presentation/screens/home_screen.dart';
import 'shared/localization/app_language.dart';
import 'shared/theme/app_theme.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _language = LanguageController();

  @override
  void initState() {
    super.initState();
    _language.restore();
  }

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppLanguageScope(
    controller: _language,
    child: ValueListenableBuilder<String>(
      valueListenable: _language,
      builder: (context, language, _) => MaterialApp(
        title: 'StadiFix',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('sw')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const SplashScreen(),
        routes: {'/home': (_) => const HomeScreen()},
      ),
    ),
  );
}
