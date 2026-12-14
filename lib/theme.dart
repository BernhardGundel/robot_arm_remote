import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Farben aus dem Design „Roboterarm Fernbedienung“.
class AppColors {
  static const bg = Color(0xFF0D1117);
  static const surface = Color(0xFF161B22);
  static const surfaceHigh = Color(0xFF212833);
  static const border = Color(0xFF2A3240);
  static const handle = Color(0xFF3A4352);
  static const accent = Color(0xFF3DDCFF);
  static const accentDeep = Color(0xFF1E9BD7);
  static const danger = Color(0xFFFF5C6C);
  static const success = Color(0xFF3DDC97);
  static const warning = Color(0xFFFFC857);
  static const text = Color(0xFFE6EDF3);
  static const textDim = Color(0xFF8B96A5);
}

/// Schrift für gesendete Zeichen und Geräte-IDs.
TextStyle mono({double size = 18, Color? color, FontWeight weight = FontWeight.w700}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color);

/// Kleine Abschnitts-Beschriftung („STEUERKREIS“).
const sectionLabel = TextStyle(
  fontSize: 11,
  letterSpacing: 1.4,
  fontWeight: FontWeight.w600,
  color: AppColors.textDim,
);

ThemeData buildTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: AppColors.bg,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.danger,
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    splashFactory: NoSplash.splashFactory,
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.55),
      showDragHandle: true,
      dragHandleColor: AppColors.handle,
      dragHandleSize: const Size(36, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.accent,
      inactiveTrackColor: AppColors.border,
      thumbColor: AppColors.accent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.bg,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(0, 44),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
