import 'package:flutter/material.dart';

class AppTheme {
  static const Color obsidianBg = Color(0xFF09090B);
  static const Color obsidianCard = Color(0xFF121217);
  static const Color obsidianElevated = Color(0xFF1A1A22);
  static const Color obsidianBorder = Color(0xFF24242E);
  static const Color neonPink = Color(0xFFEC4899);
  static const Color neonViolet = Color(0xFF8B5CF6);

  static const Color dayBg = Color(0xFFF6F8FB);
  static const Color dayCard = Color(0xFFFFFFFF);
  static const Color dayBorder = Color(0xFFE6ECF2);
  static const Color dayPrimary = Color(0xFF2563EB);
  static const Color dayInk = Color(0xFF0F172A);
  static const Color dayMuted = Color(0xFF64748B);

  static ThemeData lightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: dayPrimary,
      brightness: Brightness.light,
      surface: dayCard,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: dayBg,
      dividerColor: dayBorder,
      cardTheme: CardThemeData(
        color: dayCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: dayBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: dayBg,
        foregroundColor: dayInk,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        height: 68,
        elevation: 0,
        indicatorColor: dayPrimary.withValues(alpha: 0.11),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 21,
            color: selected ? dayPrimary : dayMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? dayPrimary : dayMuted,
          );
        }),
      ),
    );
  }

  static ThemeData nightTheme() {
    const scheme = ColorScheme.dark(
      primary: neonPink,
      secondary: neonViolet,
      surface: obsidianCard,
      onSurface: Color(0xFFFAFAFA),
      outline: obsidianBorder,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: obsidianBg,
      dividerColor: obsidianBorder,
      cardTheme: CardThemeData(
        color: obsidianCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: obsidianBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: obsidianBg,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0D0D12),
        height: 68,
        elevation: 0,
        indicatorColor: neonPink.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 21,
            color: selected ? neonPink : const Color(0xFF71717A),
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : const Color(0xFF71717A),
          );
        }),
      ),
    );
  }
}
