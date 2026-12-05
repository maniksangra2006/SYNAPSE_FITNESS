import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Dark Neumorphic Palette (matte charcoal-slate canvas enables crisp dual light/dark shadows)
  static const Color neonGreen = Color(0xFF39FF14);
  static const Color darkBg = Color(0xFF161B18);
  static const Color fieldBg = Color(0xFF1B211E);
  static const Color surfaceDepressed = Color(0xFF121614);
  static const Color fieldBorder = Color(0xFF28312C);
  static const Color neuLightShadow = Color(0xFF262E29);
  static const Color neuDarkShadow = Color(0xFF0A0D0B);
  static const Color textMuted = Color(0xFF94A39B);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      colorScheme: const ColorScheme.dark(
        primary: neonGreen,
        secondary: neonGreen,
        surface: fieldBg,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBg,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.orbitron(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
        iconTheme: const IconThemeData(color: neonGreen),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        displayMedium: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        displaySmall: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        headlineLarge: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        headlineMedium: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        headlineSmall: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.orbitron(color: Colors.white, fontWeight: FontWeight.bold),
        bodyLarge: GoogleFonts.rajdhani(color: Colors.white),
        bodyMedium: GoogleFonts.rajdhani(color: Colors.grey.shade400),
      ),
    );
  }
}
