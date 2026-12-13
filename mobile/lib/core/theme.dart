import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFF2F5F1);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0E1A16);
  static const muted = Color(0xFF6C7C74);
  static const line = Color(0xFFE2E9E1);
  static const primary = Color(0xFF0B5D4B);
  static const primaryDeep = Color(0xFF09483B);
  static const mint = Color(0xFF7FE3C4);
  static const mintSoft = Color(0xFFDDF4EA);
  static const mintInk = Color(0xFF0F6B52);
  static const darkBg = Color(0xFF0F1714);
  static const darkSurface = Color(0xFF17231E);
  static const darkLine = Color(0xFF26352E);
  static const amber = Color(0xFFE0A15A);
  static const amberSoft = Color(0xFFF6E7D6);
  static const purple = Color(0xFF7C6CF0);
  static const purpleSoft = Color(0xFFE7E3FC);
  static const blue = Color(0xFF4D8DF6);
  static const blueSoft = Color(0xFFE2ECFD);
  static const red = Color(0xFFE05252);
  static const redSoft = Color(0xFFFBE3E3);
}

class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.mintInk,
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.red,
    );
    return _base(scheme, AppColors.bg, AppColors.ink, AppColors.muted, AppColors.surface, AppColors.line);
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.mint,
      onPrimary: AppColors.darkBg,
      secondary: AppColors.mint,
      onSecondary: AppColors.darkBg,
      surface: AppColors.darkSurface,
      onSurface: Colors.white,
      error: AppColors.red,
    );
    return _base(scheme, AppColors.darkBg, Colors.white, const Color(0xFF9BAFA6), AppColors.darkSurface, AppColors.darkLine);
  }

  static ThemeData _base(
    ColorScheme scheme,
    Color bg,
    Color ink,
    Color muted,
    Color surface,
    Color line,
  ) {
    final text = _textTheme(ink, muted);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: AppColors.mintSoft,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primary, size: 24);
          }
          return IconThemeData(color: muted, size: 24);
        }),
        height: 72,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: text.bodyMedium?.copyWith(color: muted),
        labelStyle: text.bodyMedium?.copyWith(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.red, width: 1.6),
        ),
      ),
      dividerColor: line,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: TextStyle(color: bg, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: AppColors.primary,
        side: BorderSide(color: line),
        labelStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    );
  }

  static TextTheme _textTheme(Color ink, Color muted) {
    return const TextTheme().copyWith(
      displayLarge: TextStyle(fontSize: 56, height: 1.02, fontWeight: FontWeight.w800, letterSpacing: -1.6, color: ink),
      displayMedium: TextStyle(fontSize: 42, height: 1.05, fontWeight: FontWeight.w800, letterSpacing: -1.2, color: ink),
      displaySmall: TextStyle(fontSize: 32, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: ink),
      headlineLarge: TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: ink),
      headlineMedium: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: ink),
      headlineSmall: TextStyle(fontSize: 21, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: ink),
      titleLarge: TextStyle(fontSize: 20, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: ink),
      titleMedium: TextStyle(fontSize: 16, height: 1.3, fontWeight: FontWeight.w700, color: ink),
      titleSmall: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w700, color: ink),
      bodyLarge: TextStyle(fontSize: 16, height: 1.45, color: ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: ink),
      bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: muted),
      labelLarge: TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w700, color: ink),
      labelMedium: TextStyle(fontSize: 12.5, height: 1.2, fontWeight: FontWeight.w700, color: ink),
      labelSmall: TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: muted),
    );
  }
}
