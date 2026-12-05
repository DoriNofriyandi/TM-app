// Tema DN Galery v1: iOS + fintech terang.
//
// CupertinoApp tidak bisa dipakai di fork Flutter ini
// (package:flutter/cupertino.dart ikut deprecated seperti material),
// jadi gaya iOS dibangun lewat widget Material yang di-style iOS:
// large title, grouped background, sudut membulat, aksen biru.
import 'package:material_ui/material_ui.dart';

class DnColors {
  static const Color accent = Color(0xFF007AFF);
  static const Color background = Color(0xFFFFFFFF);
  static const Color groupedBackground = Color(0xFFF2F2F7);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF000000);
  static const Color secondaryText = Color(0xFF8E8E93);
  static const Color separator = Color(0xFFC6C6C8);
  static const Color destructive = Color(0xFFFF3B30);
  static const Color success = Color(0xFF34C759);
  static const Color placeholder = Color(0xFFE5E5EA);
}

class DnTheme {
  static ThemeData get light {
    const textTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 34,
        fontWeight: FontWeight.w700,
        color: DnColors.text,
        height: 1.1,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: DnColors.text,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: DnColors.text,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.w400,
        color: DnColors.text,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: DnColors.text,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: DnColors.secondaryText,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: DnColors.accent,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: DnColors.background,
      colorScheme: const ColorScheme.light(
        primary: DnColors.accent,
        secondary: DnColors.accent,
        surface: DnColors.card,
        error: DnColors.destructive,
      ),
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: DnColors.background,
        foregroundColor: DnColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: DnColors.text,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: DnColors.separator,
        thickness: 0.5,
        space: 0,
      ),
    );
  }
}

/// Sudut membulat gaya iOS.
const double dnCorner = 12;
