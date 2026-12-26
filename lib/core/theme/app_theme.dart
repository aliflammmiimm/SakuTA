import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tema global SakuTA berbasis font Poppins **offline lokal** (`assets/fonts/`)
/// dan gaya flat minimalist cozy.
abstract final class AppTheme {
  static ThemeData light() {
    final poppinsTextTheme = ThemeData.light().textTheme.apply(
          fontFamily: 'Poppins',
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.textPrimary,
        secondary: AppColors.primaryTint,
        onSecondary: AppColors.textPrimary,
        surface: AppColors.background,
        onSurface: AppColors.textPrimary,
        error: AppColors.alertCoral,
        onError: Colors.white,
        outline: AppColors.border,
      ),
      textTheme: poppinsTextTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
