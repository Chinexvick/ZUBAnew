import 'package:flutter/material.dart';

/// Zualingo brand tokens.
/// Greens come from zualingo.app (styles.css) and from Nuru's mint glow on the website bots.
class Z {
  // brand greens
  static const forest = Color(0xFF0D5318); // --green, primary buttons, headings on mint
  static const leaf = Color(0xFF008515); // --green-text, links and active states
  static const glow = Color(0xFF84C0A2); // bot eye glow
  static const mint = Color(0xFFC4E8D8); // bot body wash
  static const mintSoft = Color(0xFFE6F5EE); // tiles, chips
  static const mintPale = Color(0xFFF3FAF6); // page tint
  static const lime = Color(0xFFCAFFD2); // --mint highlight

  // neutrals from the website
  static const navy = Color(0xFF0B1930);
  static const ink = Color(0xFF14233A);
  static const slate = Color(0xFF34445B);
  static const muted = Color(0xFF68778A);
  static const border = Color(0xFFE3EAE7);
  static const bg = Color(0xFFF7FAF8);
  static const white = Colors.white;

  // support
  static const sun = Color(0xFFF6B73C);
  static const coral = Color(0xFFEF6B4F);
  static const sky = Color(0xFF3E8EDE);

  static const r12 = BorderRadius.all(Radius.circular(12));
  static const r16 = BorderRadius.all(Radius.circular(16));
  static const r20 = BorderRadius.all(Radius.circular(20));
  static const r24 = BorderRadius.all(Radius.circular(24));

  static List<BoxShadow> soft = [
    BoxShadow(color: const Color(0xFF0B1930).withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 6)),
  ];
  static List<BoxShadow> lift = [
    BoxShadow(color: const Color(0xFF0B1930).withValues(alpha: .10), blurRadius: 30, offset: const Offset(0, 12)),
  ];
}

/// Inter everywhere, as on the website.
TextStyle t(double size, {FontWeight w = FontWeight.w500, Color c = Z.ink, double? h, double? ls}) => TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      letterSpacing: ls ?? (size >= 22 ? -.5 : (size >= 16 ? -.2 : 0)),
    );

ThemeData zTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: Z.bg,
      colorScheme: ColorScheme.fromSeed(seedColor: Z.forest, primary: Z.forest, surface: Z.white),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
