import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ghana-inspired color palette: gold, green, red from the flag, plus modern darks.
class AppColors {
  // Primary Brand
  static const primary = Color(0xFF006B3F); // Ghana green
  static const primaryLight = Color(0xFF1A8A56);
  static const primaryDark = Color(0xFF004D2C);

  // Accent — Ghana Gold
  static const gold = Color(0xFFFCD116);
  static const goldLight = Color(0xFFFFF3A0);
  static const goldDark = Color(0xFFD4A800);

  // Accent 2 — Ghana Red
  static const red = Color(0xFFCE1126);
  static const redLight = Color(0xFFFFE5E8);

  // Backgrounds
  static const bg = Color(0xFFF6F7F9);
  static const cardBg = Color(0xFFFFFFFF);
  static const darkBg = Color(0xFF0D1117);
  static const darkCard = Color(0xFF161B22);

  // Text
  static const textDark = Color(0xFF0D1117);
  static const textMedium = Color(0xFF57606A);
  static const textLight = Color(0xFF8B949E);
  static const textOnPrimary = Color(0xFFFFFFFF);

  // Status
  static const success = Color(0xFF2EA043);
  static const warning = Color(0xFFD29922);
  static const error = Color(0xFFF85149);
  static const info = Color(0xFF388BFD);

  // Category colors
  static const concerts = Color(0xFFCE1126);
  static const campus = Color(0xFF006B3F);
  static const conferences = Color(0xFF0969DA);
  static const festivals = Color(0xFFFCD116);
  static const sports = Color(0xFFE85D04);
  static const arts = Color(0xFF9B59B6);

  // Divider / Border
  static const divider = Color(0xFFD0D7DE);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.gold,
        error: AppColors.error,
        surface: AppColors.bg,
      ),
      textTheme: GoogleFonts.nunitoTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: GoogleFonts.nunito(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          textStyle: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.bg,
        selectedColor: AppColors.primary,
        labelStyle: GoogleFonts.nunito(fontSize: 12, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
