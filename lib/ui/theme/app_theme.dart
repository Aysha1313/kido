import 'package:flutter/material.dart';

class AppTheme {
  // ── Brand colors ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1A237E); // deep indigo
  static const Color primaryLight = Color(0xFF3949AB);
  static const Color accent = Color(0xFFFFD600); // gold
  static const Color surface = Color(0xFF263238); // dark blue-grey
  static const Color background = Color(0xFF102027);
  static const Color cardBackground = Color(0xFF1E2D36);
  static const Color success = Color(0xFF00C853);
  static const Color error = Color(0xFFFF1744);
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF90A4AE);

  // ── Suit colors ───────────────────────────────────────────────────────────
  static const Color spades = Color(0xFF1A237E);
  static const Color hearts = Color(0xFFD32F2F);
  static const Color diamonds = Color(0xFFD32F2F);
  static const Color clubs = Color(0xFF1A237E);

  static Color suitColor(String suit) {
    switch (suit) {
      case 'H':
      case 'D':
        return hearts;
      default:
        return spades;
    }
  }

  // ── Player colors ─────────────────────────────────────────────────────────
  static const Color north = Color(0xFF1565C0);
  static const Color east = Color(0xFF6A1B9A);
  static const Color south = Color(0xFF1B5E20);
  static const Color west = Color(0xFF880E4F);

  static Color playerColor(String player) {
    switch (player) {
      case 'N':
        return north;
      case 'E':
        return east;
      case 'S':
        return south;
      case 'W':
        return west;
      default:
        return primary;
    }
  }

  static String playerName(String p) {
    switch (p) {
      case 'N':
        return 'North';
      case 'E':
        return 'East';
      case 'S':
        return 'South';
      case 'W':
        return 'West';
      default:
        return p;
    }
  }

  // ── ThemeData ─────────────────────────────────────────────────────────────
  static ThemeData get theme => ThemeData(
        brightness: Brightness.dark,
        primaryColor: primary,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: accent,
          surface: surface,
          error: error,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: surface,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: textPrimary,
            letterSpacing: 1.2,
          ),
        ),
        cardTheme: CardThemeData(
          color: cardBackground,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: textPrimary),
          headlineMedium: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textPrimary),
          titleLarge: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textPrimary),
          titleMedium: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: textPrimary),
          bodyLarge: TextStyle(fontSize: 16, color: textPrimary),
          bodyMedium: TextStyle(fontSize: 14, color: textSecondary),
          labelLarge: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textPrimary),
        ),
      );
}
