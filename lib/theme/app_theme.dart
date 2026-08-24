import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens for Sandbadnet, mirrored 1:1 from the HTML design
/// prototype so the shipped app matches it exactly. Keep this file as the
/// single source of truth for color/type — screens should reference
/// [SandColors] and [SandType] rather than hard-coding values.
class SandColors {
  SandColors._();

  static const ink = Color(0xFF15120F);
  static const ink2 = Color(0xFF0F0D0B);
  static const panel = Color(0xFF1E1912);
  static const panelRaised = Color(0xFF26201A);
  static const panelLine = Color(0xFF34291D);

  static const sand = Color(0xFFD9A15B);
  static const sandBright = Color(0xFFF0BD78);
  static const sandDim = Color(0xFF8C7048);

  static const ember = Color(0xFFE2703F);
  static const sage = Color(0xFF8AB07A);
  static const rust = Color(0xFFC1543C);

  static const linen = Color(0xFFEDE3D3);
  static const mist = Color(0xFFA89C88);
  static const mistDim = Color(0xFF6F6455);
}

class SandType {
  SandType._();

  static TextStyle display({double size = 22, FontWeight weight = FontWeight.w700, Color? color}) =>
      GoogleFonts.bricolageGrotesque(fontSize: size, fontWeight: weight, color: color ?? SandColors.linen, letterSpacing: -0.2);

  static TextStyle body({double size = 14, FontWeight weight = FontWeight.w500, Color? color}) =>
      GoogleFonts.hankenGrotesk(fontSize: size, fontWeight: weight, color: color ?? SandColors.linen);

  static TextStyle mono({double size = 12, FontWeight weight = FontWeight.w500, Color? color}) =>
      GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color ?? SandColors.mist);
}

ThemeData buildSandbadnetTheme() {
  final base = ThemeData.dark(useMaterial3: true);

  return base.copyWith(
    scaffoldBackgroundColor: SandColors.ink,
    canvasColor: SandColors.ink,
    primaryColor: SandColors.sand,
    colorScheme: base.colorScheme.copyWith(
      primary: SandColors.sand,
      secondary: SandColors.ember,
      surface: SandColors.panel,
      error: SandColors.rust,
      onPrimary: SandColors.ink,
      onSurface: SandColors.linen,
    ),
    textTheme: GoogleFonts.hankenGroteskTextTheme(base.textTheme).apply(
      bodyColor: SandColors.linen,
      displayColor: SandColors.linen,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: SandColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: SandType.display(size: 18),
      iconTheme: const IconThemeData(color: SandColors.linen),
    ),
    cardColor: SandColors.panelRaised,
    dividerColor: SandColors.panelLine,
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? SandColors.sand.withValues(alpha: 0.35) : SandColors.panelRaised,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? SandColors.sandBright : SandColors.mist,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SandColors.sand,
        foregroundColor: SandColors.ink,
        textStyle: SandType.body(weight: FontWeight.w700, size: 15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SandColors.linen,
        side: const BorderSide(color: SandColors.panelLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SandColors.ink2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SandColors.panelLine)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SandColors.panelLine)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: SandColors.sandDim)),
      hintStyle: SandType.mono(color: SandColors.mistDim),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: SandColors.panel,
      selectedItemColor: SandColors.sandBright,
      unselectedItemColor: SandColors.mistDim,
      selectedLabelStyle: SandType.body(size: 11, weight: FontWeight.w700),
      unselectedLabelStyle: SandType.body(size: 11, weight: FontWeight.w600),
      type: BottomNavigationBarType.fixed,
    ),
  );
}
