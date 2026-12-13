import 'package:flutter/material.dart';

class AppColors {
  static const bg = Color(0xFFF4F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF5B6579);
  static const line = Color(0xFFE1E6F0);
  static const primary = Color(0xFF4338CA);
  static const primaryDeep = Color(0xFF312E81);
  static const primaryLight = Color(0xFFA5B4FC);
  static const mint = Color(0xFF22D3EE);
  static const mintSoft = Color(0xFFE0F7FC);
  static const mintInk = Color(0xFF0E7490);
  static const darkBg = Color(0xFF0A0F1E);
  static const darkSurface = Color(0xFF131A2E);
  static const darkLine = Color(0xFF26314F);
  static const amber = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFEF3C7);
  static const purple = Color(0xFF8B5CF6);
  static const purpleSoft = Color(0xFFEDE9FE);
  static const blue = Color(0xFF2563EB);
  static const blueSoft = Color(0xFFDBEAFE);
  static const success = Color(0xFF0F9D58);
  static const successSoft = Color(0xFFE3F6EC);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFDE8E8);
}

class AppTheme {
  static const fontBody = 'Manrope';
  static const fontDisplay = 'Sora';

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.mintInk,
      onSecondary: Colors.white,
      tertiary: AppColors.purple,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.red,
    );
    return _base(
      scheme,
      AppColors.bg,
      AppColors.ink,
      AppColors.muted,
      AppColors.surface,
      AppColors.line,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.darkBg,
      secondary: AppColors.mint,
      onSecondary: AppColors.darkBg,
      tertiary: AppColors.purple,
      surface: AppColors.darkSurface,
      onSurface: Color(0xFFF2F4FF),
      error: AppColors.red,
    );
    return _base(
      scheme,
      AppColors.darkBg,
      const Color(0xFFF2F4FF),
      const Color(0xFF9AA3C0),
      AppColors.darkSurface,
      AppColors.darkLine,
    );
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
      fontFamily: fontBody,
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
        labelTextStyle: WidgetStatePropertyAll(
          text.labelSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.primary, size: 25);
          }
          return IconThemeData(color: muted, size: 25);
        }),
        height: 76,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: muted),
        labelStyle: text.bodyMedium?.copyWith(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.red, width: 1.8),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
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
      displayLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 54,
        height: 1.02,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.8,
        color: ink,
      ),
      displayMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 40,
        height: 1.05,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.4,
        color: ink,
      ),
      displaySmall: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 31,
        height: 1.1,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        color: ink,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 27,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
        color: ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 21,
        height: 1.25,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: ink,
      ),
      titleLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 16.5,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      titleSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 14.5,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 16.5,
        height: 1.45,
        color: ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 15,
        height: 1.45,
        color: ink,
      ),
      bodySmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.4,
        color: muted,
      ),
      labelLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 14.5,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      labelMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.2,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      labelSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 11.5,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
    );
  }
}
