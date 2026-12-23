import 'package:flutter/material.dart';

class AppTheme {
  static const green = Color(0xFF6DFF8A);
  static const mint = Color(0xFFB6F7C7);
  static const charcoal = Color(0xFF111512);
  static const panel = Color(0xFF181D19);
  static const panelLight = Color(0xFF202620);

  static ThemeData dark() {
    final scheme = const ColorScheme.dark(
      primary: green,
      onPrimary: Colors.black,
      secondary: mint,
      surface: panel,
      onSurface: Color(0xFFF1F5F2),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: charcoal,
      colorScheme: scheme,
      dividerColor: Colors.white10,
      appBarTheme: const AppBarTheme(
        backgroundColor: charcoal,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: mint,
          side: const BorderSide(color: Colors.white12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panelLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Colors.white38),
      ),
    );
  }
}
