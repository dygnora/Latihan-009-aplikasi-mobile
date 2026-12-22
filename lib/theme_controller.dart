import 'package:flutter/material.dart';

/// Mengelola state tema Siang (Light) dan Malam (Dark) di seluruh aplikasi.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static bool get isDark => mode.value == ThemeMode.dark;

  static void toggle() {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
  }
}

/// Definisi tema terpusat Material 3 bernuansa Amber untuk mode Siang & Malam.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryAmber = isDark ? Colors.amber.shade400 : Colors.amber.shade700;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.amber,
      brightness: brightness,
      primary: primaryAmber,
      secondary: isDark ? Colors.amber.shade300 : Colors.amber.shade600,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF14120E)
          : const Color(0xFFFFFBF2),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? const Color(0xFF1D1811)
            : const Color(0xFFFFF5DC),
        foregroundColor: isDark ? Colors.amber.shade200 : Colors.black87,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF1E1B16) : Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark
                ? Colors.amber.shade900.withAlpha(110)
                : Colors.amber.shade100,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1E1B16) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryAmber, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amber.shade700,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: isDark
            ? Colors.amber.shade800.withAlpha(140)
            : Colors.amber.shade200,
        checkmarkColor: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primaryAmber,
      ),
    );
  }
}
