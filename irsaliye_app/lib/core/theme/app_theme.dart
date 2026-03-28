import 'package:flutter/material.dart';

ThemeData buildAppTheme() {
  const base = Color(0xFF0F5B4F);
  final scheme = ColorScheme.fromSeed(
    seedColor: base,
    brightness: Brightness.light,
    primary: const Color(0xFF0E5B51),
    secondary: const Color(0xFFCC8B3F),
    surface: const Color(0xFFFFFCF6),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF4EBDD),
    textTheme: Typography.material2021().black.apply(
          bodyColor: const Color(0xFF17332F),
          displayColor: const Color(0xFF17332F),
        ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 54),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE4DACA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE4DACA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF0E5B51), width: 1.5),
      ),
    ),
  );
}
