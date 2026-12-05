import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ZuaLingo brand colours (from the designer's file) and the dark palette from the reference video.
class Zc {
  // brand
  static const green = Color(0xFF0D5318); // deep forest green buttons
  static const greenText = Color(0xFF008515);
  static const leaf = Color(0xFF2DBE2A); // bright logo green
  static const mint = Color(0xFFCAFFD2);
  static const mintWash = Color(0xFFEFFBF2);
  static const lime = Color(0xFF8CFF3C); // Nuru's glow
  static const ink = Color(0xFF14233A);
  static const muted = Color(0xFF68778A);
  static const border = Color(0xFFE3EAE7);
  static const disabled = Color(0xFFD6DBD8);
  static const gold = Color(0xFFF5B301);
  static const danger = Color(0xFFE0573A);

  // dark — the reference video
  static const night = Color(0xFF1E1E1E);
  static const night2 = Color(0xFF282828);
  static const surface = Color(0xFF353535);
  static const surface2 = Color(0xFF3D3D3F);
  static const nightMuted = Color(0xFF9A9A9F);
}

/// Colours a screen asks for; one set for light (brand) and one for dark (video).
class Palette extends ThemeExtension<Palette> {
  final Color bg, bg2, card, card2, text, sub, line, accent, onAccent, pill, onPill, glass;
  final bool dark;
  const Palette({required this.bg, required this.bg2, required this.card, required this.card2, required this.text, required this.sub, required this.line, required this.accent, required this.onAccent, required this.pill, required this.onPill, required this.glass, required this.dark});

  static const light = Palette(
    bg: Color(0xFFF7FAF8), bg2: Colors.white, card: Colors.white, card2: Zc.mintWash, text: Zc.ink, sub: Zc.muted,
    line: Zc.border, accent: Zc.green, onAccent: Colors.white, pill: Zc.green, onPill: Colors.white, glass: Color(0xCCFFFFFF), dark: false,
  );
  static const night = Palette(
    bg: Zc.night, bg2: Zc.night2, card: Zc.surface, card2: Zc.surface2, text: Colors.white, sub: Zc.nightMuted,
    line: Color(0x22FFFFFF), accent: Colors.white, onAccent: Colors.black, pill: Colors.white, onPill: Colors.black, glass: Color(0x66353535), dark: true,
  );

  @override
  Palette copyWith() => this;
  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) => t < .5 ? this : (other as Palette);
}

extension Pal on BuildContext {
  Palette get p => Theme.of(this).extension<Palette>()!;
}

const sora = 'Sora';
const inter = 'Inter';

/// Headlines: Sora, the same face as zualingo.app. (The old `italic` flag is kept so existing calls compile; it is ignored.)
TextStyle display(double size, {Color? color, bool italic = false, FontWeight? weight}) =>
    TextStyle(fontFamily: sora, fontFamilyFallback: const [inter], fontSize: size, height: 1.15, color: color, letterSpacing: size > 24 ? -.6 : -.2, fontWeight: weight ?? FontWeight.w700);

ThemeData buildTheme(bool dark) {
  final pal = dark ? Palette.night : Palette.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: pal.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: Zc.green, brightness: dark ? Brightness.dark : Brightness.light, primary: dark ? Colors.white : Zc.green, surface: pal.card),
    splashFactory: InkSparkle.splashFactory,
    fontFamily: inter,
    extensions: [pal],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: inter, bodyColor: pal.text, displayColor: pal.text),
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, foregroundColor: pal.text, systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Zc.surface : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: TextStyle(color: pal.sub),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: pal.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: pal.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: dark ? Colors.white54 : Zc.green, width: 1.4)),
    ),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: dark ? Zc.surface2 : Zc.ink, contentTextStyle: const TextStyle(color: Colors.white), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: pal.bg2, showDragHandle: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
  );
}
