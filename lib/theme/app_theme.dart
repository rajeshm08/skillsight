// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  static const sidebar = Color(0xFF101B3A);
  static const background = Color(0xFFF3F5FA);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF14213D);
  static const muted = Color(0xFF5B6478);
  static const primary = Color(0xFF2F5BEA);
  static const pass = Color(0xFF12805C);
  static const partial = Color(0xFFB45309);
  static const fail = Color(0xFFC2362B);
  static const border = Color(0xFFDDE3EE);
}

abstract final class AppTheme {
  static ThemeData get theme {
    final googleTextTheme = GoogleFonts.plusJakartaSansTextTheme();
    final textTheme = TextTheme(
      displayLarge: googleTextTheme.displayLarge,
      displayMedium: googleTextTheme.displayMedium,
      displaySmall: googleTextTheme.displaySmall?.copyWith(fontSize: 28),
      headlineLarge: googleTextTheme.headlineLarge,
      headlineMedium: googleTextTheme.headlineMedium,
      headlineSmall: googleTextTheme.headlineSmall?.copyWith(fontSize: 28),
      titleLarge: googleTextTheme.titleLarge?.copyWith(fontSize: 18),
      titleMedium: googleTextTheme.titleMedium?.copyWith(fontSize: 15),
      titleSmall: googleTextTheme.titleSmall,
      bodyLarge: googleTextTheme.bodyLarge?.copyWith(fontSize: 15),
      bodyMedium: googleTextTheme.bodyMedium?.copyWith(fontSize: 15),
      bodySmall: googleTextTheme.bodySmall?.copyWith(fontSize: 13),
      labelLarge: googleTextTheme.labelLarge,
      labelMedium: googleTextTheme.labelMedium,
      labelSmall: googleTextTheme.labelSmall,
    );
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.primary,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        error: AppColors.fail,
        onError: Colors.white,
      ),
      textTheme: textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.border,
      ),
    );
  }
}
