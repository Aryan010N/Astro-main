import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic spacing scale for all Astro apps.
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
}

/// Coherent shape radius scale with role-specific variation.
class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 22.0;
  static const double pill = 999.0;
}

/// Reusable shadows, gradients, and surface decorations.
class AppDecorations {
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1B204A),
      Color(0xFF121633),
      Color(0xFF0E1228),
    ],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF181D3D),
      Color(0xFF121630),
    ],
  );

  static const LinearGradient goldCtaGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFFFD166),
      Color(0xFFF5A623),
    ],
  );

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF03050F).withValues(alpha: 0.45),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get goldGlowShadow => [
        BoxShadow(
          color: AppTheme.goldAccent.withValues(alpha: 0.22),
          blurRadius: 24,
          spreadRadius: 1,
          offset: const Offset(0, 6),
        ),
      ];
}

class AppTheme {
  // Core Midnight Indigo Palette
  static const Color midnightBackground = Color(0xFF090C1A);
  static const Color midnightSurface = Color(0xFF12162F);
  static const Color midnightCard = Color(0xFF181D3D);
  static const Color midnightElevated = Color(0xFF202752);
  static const Color midnightBorder = Color(0xFF2B3363);

  // Burnished Gold & Nebula Accents
  static const Color goldAccent = Color(0xFFF5B041);
  static const Color goldLight = Color(0xFFFFD97D);
  static const Color goldDark = Color(0xFFC78210);
  static const Color cosmicViolet = Color(0xFF6C5CE7);

  // Typography Foreground Hierarchy
  static const Color textPrimary = Color(0xFFF8F9FE);
  static const Color textSecondary = Color(0xFFA6B1DE);
  static const Color textMuted = Color(0xFF6F7BA8);

  // Semantic Status Colors (always paired with text/iconography)
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: midnightBackground,
      colorScheme: const ColorScheme.dark(
        primary: goldAccent,
        onPrimary: midnightBackground,
        secondary: goldLight,
        onSecondary: midnightBackground,
        surface: midnightSurface,
        onSurface: textPrimary,
        error: error,
        onError: textPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.lora(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textPrimary,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        displayMedium: GoogleFonts.lora(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          height: 1.25,
        ),
        headlineSmall: GoogleFonts.lora(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
          height: 1.3,
        ),
        titleLarge: GoogleFonts.lora(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 15,
          color: textPrimary,
          height: 1.45,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 13.5,
          color: textSecondary,
          height: 1.45,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          color: textMuted,
          height: 1.4,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: midnightBackground,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textSecondary,
          letterSpacing: 0.4,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: midnightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 16,
        ),
        hintStyle: GoogleFonts.inter(color: textMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: midnightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: midnightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: goldAccent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          borderSide: const BorderSide(color: error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldAccent,
          foregroundColor: midnightBackground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: midnightSurface,
        selectedColor: goldAccent.withValues(alpha: 0.18),
        side: const BorderSide(color: midnightBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: GoogleFonts.inter(fontSize: 12, color: textSecondary),
      ),
      cardTheme: CardThemeData(
        color: midnightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: midnightBorder, width: 1),
        ),
      ),
    );
  }
}
