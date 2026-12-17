// Design system do Discente+: paleta de cores, sombras padronizadas e ThemeData Material 3.
import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF0F5F2E);        // --primary
  static const Color primaryLight = Color(0xFF1F7A3E);   // --primary-light
  static const Color primaryVibrant = Color(0xFF1FAA59); // --primary-vibrant
  static const Color primaryBg = Color(0xFFE8F5E9);      // --primary-bg

  static const Color bgPage = Color(0xFFF6F7FB);         // --bg-page
  static const Color surface = Colors.white;
  static const Color inputBg = Color(0xFFF8FAFC);

  static const Color textMain = Color(0xFF1E293B);       // --text-main
  static const Color textMuted = Color(0xFF64748B);      // --text-muted
  static const Color sectionTitle = Color(0xFF666666);

  static const Color border = Color(0xFFE2E8F0);
  static const Color danger = Color(0xFFD32F2F);         // --danger
  static const Color warning = Color(0xFFD97706);
}

class AppShadows {
  static List<BoxShadow> get header => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.15),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get card => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get actionCard => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 15,
          offset: const Offset(0, 5),
        ),
      ];

  static List<BoxShadow> get primaryButton => [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: 0.25),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Oxanium',
      scaffoldBackgroundColor: AppColors.bgPage,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1B5E20),
        primary: AppColors.primary,
        secondary: const Color(0xFF4CAF50),
        surface: AppColors.surface,
        error: AppColors.danger,
      ),

      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),

      // Equivalente ao .ui-btn-primary
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Oxanium',
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Equivalente ao .ui-btn-outline
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(double.infinity, 42),
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Oxanium',
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // Equivalente ao .ui-input-group e .ui-input-field
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
    );
  }
}