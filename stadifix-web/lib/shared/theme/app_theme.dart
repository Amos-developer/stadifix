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

/// Corner sizes shared by the entire StadiFix interface.
/// Circular avatars, artwork and progress dots retain their natural shape.
abstract final class AppRadii {
  static const double indicator = 3;
  static const double small = 6;
  static const double control = 8;
  static const double card = 10;
  static const double feature = 12;
  static const double panel = 14;

  static const controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(control)),
  );
  static const cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(card)),
  );
  static const panelShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(panel)),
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
        centerTitle: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: AppRadii.controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: AppRadii.controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: AppRadii.controlShape),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(shape: AppRadii.controlShape),
      ),
      cardTheme: base.cardTheme.copyWith(shape: AppRadii.cardShape),
      chipTheme: base.chipTheme.copyWith(shape: AppRadii.controlShape),
      dialogTheme: base.dialogTheme.copyWith(shape: AppRadii.panelShape),
      popupMenuTheme: base.popupMenuTheme.copyWith(shape: AppRadii.cardShape),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.panel),
          ),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.softBlue,
      ),
    );
  }
}
