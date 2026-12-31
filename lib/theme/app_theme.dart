// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppColors {
  static const sidebar = Color(0xFF171433);
  static const sidebarText = Color(0xFFC9C6E3);
  static const activeSidebar = Color(0xFF2D2859);
  static const background = Color(0xFFF3F2FA);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1C1A33);
  static const muted = Color(0xFF625F7A);
  static const primary = Color(0xFF5B45E0);
  static const achievementGold = Color(0xFFE9A21F);
  static const pass = Color(0xFF16825D);
  static const partial = Color(0xFFB86E00);
  static const fail = Color(0xFFC23B3B);
  static const border = Color(0xFFE3E1F0);
  static const onPrimary = Color(0xFFFFFFFF);
  static const codeSurface = Color(0xFF171433);
  static const primarySoft = Color(0xFFF0EEFC);
  static const shadow = Color(0x0B1C1A33);
  static List<Color> get activityLevels => <Color>[
    border,
    pass.withValues(alpha: 0.16),
    pass.withValues(alpha: 0.36),
    pass.withValues(alpha: 0.62),
    pass,
  ];
}

abstract final class AppTextStyles {
  static TextStyle get code =>
      GoogleFonts.robotoMono(fontSize: 14, color: AppColors.text);
}

abstract final class AppTheme {
  static ThemeData get theme {
    final body = GoogleFonts.plusJakartaSansTextTheme();
    final headings = GoogleFonts.spaceGroteskTextTheme();
    final textTheme = TextTheme(
      displayLarge: headings.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      displayMedium: headings.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      displaySmall: headings.displaySmall?.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w700,
      ),
      headlineLarge: headings.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: headings.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: headings.headlineSmall?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: headings.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: headings.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      titleSmall: headings.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: body.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: body.bodyMedium?.copyWith(fontSize: 15),
      bodySmall: body.bodySmall?.copyWith(fontSize: 13),
      labelLarge: body.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: body.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: body.labelSmall?.copyWith(fontSize: 12),
    );
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: AppColors.activeSidebar,
        onPrimaryContainer: AppColors.sidebarText,
        secondary: AppColors.achievementGold,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        error: AppColors.fail,
        onError: AppColors.onPrimary,
      ),
      textTheme: textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.text.withValues(alpha: 0.045),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.background,
        selectedColor: AppColors.primary.withValues(alpha: 0.12),
        disabledColor: AppColors.background,
        labelStyle: textTheme.labelMedium!.copyWith(color: AppColors.text),
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppColors.text,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: textTheme.bodyMedium!.copyWith(color: AppColors.muted),
        labelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: textTheme.labelLarge,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.sidebar,
        indicatorColor: AppColors.activeSidebar,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: AppColors.sidebarText,
            size: states.contains(WidgetState.selected) ? 24 : 22,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSmall!.copyWith(
            color: AppColors.sidebarText,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.border,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.text,
        contentTextStyle: textTheme.bodyMedium!.copyWith(
          color: AppColors.onPrimary,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.text,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall!.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}
