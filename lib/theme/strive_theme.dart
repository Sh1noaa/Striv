import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class StrivePalette {
  final String id;
  final String name;
  final int price;
  final Color brand50;
  final Color brand100;
  final Color brand200;
  final Color brand300;
  final Color brand400;
  final Color brand500;
  final Color brand600;
  final Color brand700;
  final Color brand800;
  final Color accent;
  final Color ctaDark;
  final Color glowStart;
  final Color glowEnd;

  const StrivePalette({
    required this.id,
    required this.name,
    required this.price,
    required this.brand50,
    required this.brand100,
    required this.brand200,
    required this.brand300,
    required this.brand400,
    required this.brand500,
    required this.brand600,
    required this.brand700,
    required this.brand800,
    required this.accent,
    this.ctaDark = const Color(0xFF0B1226),
    this.glowStart = const Color(0xFFCCE0FF),
    this.glowEnd = const Color(0xFFF3F8FF),
  });
}

class StriveColors {
  // Dreamy Sky-Blue + Midnight Navy Core Tokens (matching uploaded reference)
  static const Color midnight = Color(0xFF0B1226);
  static const Color midnightSoft = Color(0xFF17223B);

  static const Color skyGlow = Color(0xFFC9DFFF);
  static const Color skyMist = Color(0xFFEAF2FF);
  static const Color skyLight = Color(0xFFF3F8FF);

  static const Color lime50 = Color(0xFFF0FDF4);
  static const Color lime100 = Color(0xFFDCFCE7);
  static const Color lime400 = Color(0xFF34D399);
  static const Color lime500 = Color(0xFF10B981);
  static const Color lime600 = Color(0xFF059669);
  static const Color limeInk = Color(0xFF065F46);

  static const Color cobalt50 = Color(0xFFEEF0FF);
  static const Color cobalt100 = Color(0xFFE0E3FF);
  static const Color cobalt300 = Color(0xFF99A0FF);
  static const Color cobalt500 = Color(0xFF3E38E8);
  static const Color cobalt600 = Color(0xFF221AB2);
  static const Color cobalt700 = Color(0xFF1A148F);

  static const Color gold = Color(0xFFF5B700);
  static const Color goldDark = Color(0xFFD19A00);
  static const Color goldSoft = Color(0xFFFFF8E1);

  static const Color orange = Color(0xFFF9842C);
  static const Color orangeDark = Color(0xFFD96916);
  static const Color orangeSoft = Color(0xFFFFF4EA);
  static const Color orangeBorder = Color(0xFFFCD6B5);
  static const Color orangeInk = Color(0xFFB3530C);

  static const Color red = Color(0xFFEF4444);
  static const Color redDark = Color(0xFFDC2626);
  static const Color redSoft = Color(0xFFFFF1F2);
  static const Color redBorder = Color(0xFFFECDD3);
  static const Color redInk = Color(0xFFBE123C);

  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldInk = Color(0xFF047857);

  static const Color iceBg = Color(0xFFEDF8FF);
  static const Color iceBorder = Color(0xFFBDE6FF);
  static const Color iceInk = Color(0xFF126FA8);

  // Calm Airy Neutral Hierarchy (crisp contrast & indigo-tinted elevation)
  static const Color ink = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF5B677D);
  static const Color inkLight = Color(0xFF7B889E);
  static const Color line = Color(0xFFE6EAF5);
  static const Color well = Color(0xFFF0F2FA);
  static const Color bg = Color(0xFFF6F7FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color cardSoft = Color(0xFFF3F5FF);

  static const List<StrivePalette> palettes = [
    // Default: Striv Royal Indigo (#221AB2) matching official Striv logo + Airy Lavender-Mist
    StrivePalette(
      id: 'strive',
      name: 'Striv Royal',
      price: 0,
      brand50: Color(0xFFEEF0FF),
      brand100: Color(0xFFE0E3FF),
      brand200: Color(0xFFC5CAFF),
      brand300: Color(0xFF99A0FF),
      brand400: Color(0xFF6B73FA),
      brand500: Color(0xFF3E38E8),
      brand600: Color(0xFF221AB2),
      brand700: Color(0xFF1A148F),
      brand800: Color(0xFF130E6B),
      accent: Color(0xFF6B73FA),
      ctaDark: Color(0xFF110E4B),
      glowStart: Color(0xFFC8CCFF),
      glowEnd: Color(0xFFF5F6FF),
    ),
    // Classic Sky Companion Blue
    StrivePalette(
      id: 'sky',
      name: 'Sky Companion',
      price: 100,
      brand50: Color(0xFFEBF3FF),
      brand100: Color(0xFFD8E8FF),
      brand200: Color(0xFFB3D1FF),
      brand300: Color(0xFF7FB1FF),
      brand400: Color(0xFF5495FF),
      brand500: Color(0xFF3B82F6),
      brand600: Color(0xFF2563EB),
      brand700: Color(0xFF1D4ED8),
      brand800: Color(0xFF1E3A8A),
      accent: Color(0xFF60A5FA),
      ctaDark: Color(0xFF0B1226),
      glowStart: Color(0xFFC3DCFF),
      glowEnd: Color(0xFFF4F9FF),
    ),
    // Soft Sage Mint
    StrivePalette(
      id: 'cobalt',
      name: 'Fresh Sage',
      price: 120,
      brand50: Color(0xFFECFDF5),
      brand100: Color(0xFFD1FAE5),
      brand200: Color(0xFFA7F3D0),
      brand300: Color(0xFF6EE7B7),
      brand400: Color(0xFF34D399),
      brand500: Color(0xFF10B981),
      brand600: Color(0xFF059669),
      brand700: Color(0xFF047857),
      brand800: Color(0xFF065F46),
      accent: Color(0xFF34D399),
      ctaDark: Color(0xFF0A1F18),
      glowStart: Color(0xFFC6F6E2),
      glowEnd: Color(0xFFF3FDF9),
    ),
    // Dreamy Lavender Indigo
    StrivePalette(
      id: 'emerald',
      name: 'Soft Lavender',
      price: 120,
      brand50: Color(0xFFF3F0FF),
      brand100: Color(0xFFE5DEFF),
      brand200: Color(0xFFCFC2FF),
      brand300: Color(0xFFAE99FF),
      brand400: Color(0xFF8C72FA),
      brand500: Color(0xFF6E52F0),
      brand600: Color(0xFF573AD9),
      brand700: Color(0xFF452AB5),
      brand800: Color(0xFF341E8F),
      accent: Color(0xFFA78BFA),
      ctaDark: Color(0xFF140D2E),
      glowStart: Color(0xFFD8CCFF),
      glowEnd: Color(0xFFF8F6FF),
    ),
    // Warm Peach Sunset
    StrivePalette(
      id: 'sunset',
      name: 'Warm Peach',
      price: 160,
      brand50: Color(0xFFFFF6ED),
      brand100: Color(0xFFFFEAD5),
      brand200: Color(0xFFFDD5B1),
      brand300: Color(0xFFFBB87E),
      brand400: Color(0xFFF7974A),
      brand500: Color(0xFFEB7B23),
      brand600: Color(0xFFD06212),
      brand700: Color(0xFFA94D10),
      brand800: Color(0xFF853E12),
      accent: Color(0xFFFBB87E),
      ctaDark: Color(0xFF231308),
      glowStart: Color(0xFFFFDCBC),
      glowEnd: Color(0xFFFFFAF5),
    ),
    // Soft Blush Rose
    StrivePalette(
      id: 'merahputih',
      name: 'Soft Blush',
      price: 200,
      brand50: Color(0xFFFFF1F3),
      brand100: Color(0xFFFFE1E6),
      brand200: Color(0xFFFEC6D0),
      brand300: Color(0xFFFA9EAD),
      brand400: Color(0xFFF27086),
      brand500: Color(0xFFE24C67),
      brand600: Color(0xFFC83550),
      brand700: Color(0xFFA5263E),
      brand800: Color(0xFF872034),
      accent: Color(0xFFFA9EAD),
      ctaDark: Color(0xFF240B12),
      glowStart: Color(0xFFFFCCD6),
      glowEnd: Color(0xFFFFF7F9),
    ),
  ];

  static StrivePalette paletteOf(String id) {
    return palettes.firstWhere((p) => p.id == id, orElse: () => palettes.first);
  }
}

class StriveTheme {
  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData build(StrivePalette palette) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: StriveColors.bg,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.brand500,
        primary: palette.brand500,
        secondary: palette.ctaDark,
        surface: StriveColors.surface,
        error: StriveColors.red,
      ),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: StriveColors.ink,
        displayColor: StriveColors.ink,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: StriveColors.bg,
        foregroundColor: StriveColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: StriveColors.line,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
