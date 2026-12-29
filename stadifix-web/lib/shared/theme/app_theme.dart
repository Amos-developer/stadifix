import 'package:flutter/material.dart';

/// The StadiFix palette is shared by the splash, authentication and app UI.
abstract final class AppColors {
  static const navy = Color(0xFF060C2D);
  static const royalBlue = Color(0xFF092C6C);
  static const primary = Color(0xFF0067DB);
  static const brightBlue = Color(0xFF0075FF);
  static const cyan = Color(0xFF49E0FF);
  static const canvas = Color(0xFFF8FAFF);
  static const surface = Colors.white;
  static const softBlue = Color(0xFFEAF3FF);
  static const muted = Color(0xFF59667F);
  static const outline = Color(0xFFB5C4D8);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navy, royalBlue, primary],
    stops: [0, 0.52, 1],
  );
}

abstract final class AppTheme {
  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          secondary: AppColors.royalBlue,
          onSecondary: Colors.white,
          tertiary: AppColors.cyan,
          onTertiary: AppColors.navy,
          surface: AppColors.surface,
          onSurface: AppColors.navy,
          primaryContainer: AppColors.softBlue,
          onPrimaryContainer: AppColors.navy,
          outline: AppColors.outline,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.canvas,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.navy,
        displayColor: AppColors.navy,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.softBlue,
      ),
    );
  }
}
