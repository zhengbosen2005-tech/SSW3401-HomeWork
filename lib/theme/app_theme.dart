import 'package:flutter/material.dart';

const primaryGreen = Color(0xFF235C45);
const pageBackground = Color(0xFFFFFEF8);
ThemeData studyTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors = ColorScheme.fromSeed(
    seedColor: primaryGreen,
    brightness: brightness,
  );
  final bg = light ? pageBackground : colors.surface;
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamilyFallback: const ['Noto Sans CJK JP', 'Noto Sans CJK SC'],
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: light ? primaryGreen : colors.primary,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: light ? primaryGreen : colors.primary,
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      selectedItemColor: light ? primaryGreen : colors.primary,
      unselectedItemColor: colors.onSurfaceVariant,
      backgroundColor: colors.surfaceContainerLow,
      selectedLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: const TextStyle(fontSize: 12),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.primary),
      ),
    ),
  );
}
