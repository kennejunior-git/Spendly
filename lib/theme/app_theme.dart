import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF12A072);
  static const primaryDark = Color(0xFF0A3D2E);
  static const background = Color(0xFFF5F8F6);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF14211C);
  static const textSecondary = Color(0xFF6B7A74);
  static const border = Color(0xFFE2E8E5);
  static const error = Color(0xFFD64545);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.surface,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}