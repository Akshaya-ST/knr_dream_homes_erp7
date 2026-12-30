import 'package:flutter/material.dart';

import '../models/models.dart';

class KnrColors {
  static const primary = Color(0xFF0F4E91);
  static const primaryDark = Color(0xFF072B56);
  static const background = Color(0xFFF2F6FB);
  static const text = Color(0xFF141B26);
  static const muted = Color(0xFF66758A);
  static const border = Color(0xFFDDE5F0);
  static const green = Color(0xFF16915B);
  static const amber = Color(0xFFE1A630);
  static const red = Color(0xFFC63941);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: KnrColors.primary,
    primary: KnrColors.primary,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: KnrColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KnrColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KnrColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: KnrColors.primary, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: KnrColors.primary,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: KnrColors.primary.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: KnrColors.primary,
    brightness: Brightness.dark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF101820),
    fontFamily: 'Roboto',
    cardColor: const Color(0xFF1B2633),
    dividerColor: const Color(0xFF334454),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF0A2746),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1B2633),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF334454)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF334454)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF79A9DF), width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF1B2633),
      indicatorColor: const Color(0xFF79A9DF).withValues(alpha: 0.18),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

Color projectStatusColor(ProjectStatus s) => switch (s) {
      ProjectStatus.planning => KnrColors.amber,
      ProjectStatus.ongoing => KnrColors.primary,
      ProjectStatus.completed => KnrColors.green,
    };

Color notificationColor(NotificationKind k) => switch (k) {
      NotificationKind.stock => KnrColors.red,
      NotificationKind.approval => KnrColors.amber,
      NotificationKind.task => KnrColors.primary,
      NotificationKind.lead => KnrColors.green,
      NotificationKind.milestone => KnrColors.primaryDark,
    };

IconData notificationIcon(NotificationKind k) => switch (k) {
      NotificationKind.stock => Icons.inventory_2_outlined,
      NotificationKind.approval => Icons.fact_check_outlined,
      NotificationKind.task => Icons.task_alt,
      NotificationKind.lead => Icons.call_outlined,
      NotificationKind.milestone => Icons.flag_outlined,
    };
