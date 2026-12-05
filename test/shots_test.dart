// Renders key screens to PNGs for a visual check (not part of the app).
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zualingo/core/places.dart';
import 'package:zualingo/core/store.dart';
import 'package:zualingo/core/theme.dart';
import 'package:zualingo/screens/auth.dart';
import 'package:zualingo/screens/kyc.dart';
import 'package:zualingo/screens/nuru.dart';
import 'package:zualingo/screens/premium.dart';
import 'package:zualingo/screens/questions.dart';
import 'package:zualingo/screens/shell.dart';
import 'package:zualingo/screens/place.dart';
import 'package:zualingo/ui/nuru_bot.dart';

const mf = '/home/claude/flutter/bin/cache/artifacts/material_fonts';
Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    final b = File(f).readAsBytesSync();
    l.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await l.load();
}

Future<void> shot(WidgetTester t, Widget w, String name, {bool dark = false, int pumps = 12}) async {
  final key = GlobalKey();
  await t.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(dark), home: w)));
  for (var i = 0; i < pumps; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('/home/claude/shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    Directory('/home/claude/shots').createSync(recursive: true);
    await _font('Roboto', ['$mf/Roboto-Regular.ttf', '$mf/Roboto-Medium.ttf', '$mf/Roboto-Bold.ttf', '$mf/Roboto-Italic.ttf']);
    await _font('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']);
    await _font('InstrumentSerif', ['assets/fonts/InstrumentSerif-Regular.ttf', 'assets/fonts/InstrumentSerif-Italic.ttf']);
  });

  testWidgets('screens', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    await t.runAsync(() => Places.load());
    store.user = {'name': 'Amara Okafor', 'username': 'amara', 'language': 'Yoruba', 'level': 0, 'premium': false};
    await shot(t, const Questions(), 'q_interests');
    await shot(t, const AuthScreen(login: false), 'auth_signup');
    await shot(t, const KycIntro(first: true), 'kyc');
    await shot(t, const Shell(), 'home_light');
    store.prefs['dark'] = true;
    await shot(t, const Shell(), 'home_dark', dark: true);
    store.prefs['dark'] = false;
    await shot(t, const NuruScreen(standalone: true), 'nuru_voice', pumps: 20);
    await shot(t, const PremiumScreen(), 'premium');
    await shot(t, Scaffold(backgroundColor: Colors.black, body: Align(alignment: Alignment.bottomCenter, child: NuruTravelPopup(placeName: 'Victoria Falls', country: 'Zambia'))), 'popup');
    await shot(t, PlaceScreen(place: Places.byId['Q43278']!), 'place', pumps: 6);
    await shot(t, const Scaffold(backgroundColor: Color(0xFF0B0F0B), body: Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [NuruBot(size: 160, dark: true), NuruBot(size: 160, dark: true, emotion: 'excited'), NuruBot(size: 160, dark: true, emotion: 'curious')]))), 'heads_dark');
    await shot(t, const Scaffold(body: Center(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [NuruBot(size: 160, dark: false), NuruBot(size: 160, dark: false, emotion: 'wink'), NuruBot(size: 160, dark: false, emotion: 'thinking')]))), 'heads_light');
  });
}
