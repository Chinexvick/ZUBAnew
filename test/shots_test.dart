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
import 'package:zualingo/screens/questions.dart';
import 'package:zualingo/screens/shell.dart';
import 'package:zualingo/screens/games.dart';
import 'package:zualingo/screens/pay.dart';
import 'package:zualingo/screens/learn.dart';
import 'package:zualingo/screens/item.dart';
import 'package:zualingo/screens/explore.dart';
import 'package:zualingo/ui/cards.dart';
import 'package:zualingo/ui/kit.dart';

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

final _photo = {'img': 'x', 'color': '#2F5D3A'};
final _place = {'type': 'place', 'id': 'a', 'name': 'Victoria Falls', 'country': 'Zambia', 'cat': 'Nature', 'photo': _photo, 'teaser': 'The smoke that thunders, where the Zambezi drops into a mile-wide chasm.'};
final _dish = {'type': 'food', 'id': 'b', 'name': 'Jollof rice', 'country': 'Nigeria', 'people': 'Yoruba', 'thumb': {'thumb': 'x', 'thumbLow': 'y'}, 'teaser': 'The pot every party argues about.'};
final _tribe = {'type': 'tribe', 'id': 'c', 'name': 'Maasai', 'region': 'East Africa', 'photo': _photo, 'teaser': 'Cattle, beadwork and the high plains.'};
final _vid = {'type': 'video', 'id': 'd', 'title': 'How to cook authentic Nigerian jollof rice, party style', 'channel': 'Flo Chinyere', 'views': 2300000, 'dur': '14:32', 'thumb': 'x', 'thumbLow': 'y'};

Widget _sample() => Builder(builder: (c) {
      final p = c.p;
      return Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.only(bottom: 130), children: [
            const TopBar(title: Text('Good evening')),
            const Padding(padding: EdgeInsets.fromLTRB(20, 10, 20, 4), child: SearchBox(hint: 'Search places, dishes, people, videos', readOnly: true)),
            const SizedBox(height: 16),
            HeroPager(items: [_place, _dish, _tribe]),
            const SectionTitle('Cook along', action: 'See all'),
            Rail(height: 212, children: [VideoTile(_vid, width: 250), VideoTile(_vid, width: 250)]),
            const SectionTitle('Places with a story', action: 'See all'),
            Rail(height: 162, children: [StoryCard(_place, width: 250, aspect: 1.55), StoryCard(_dish, width: 250, aspect: 1.55)]),
            const SectionTitle('The people'),
            Rail(height: 118, children: [PeopleDot(_tribe), PeopleDot(_tribe), PeopleDot(_tribe), PeopleDot(_tribe)]),
          ]),
        ),
        bottomNavigationBar: GlassNav(tab: 0, onTap: (_) {}),
        extendBody: true,
        backgroundColor: p.bg,
      );
    });

void main() {
  setUpAll(() async {
    Directory('/home/claude/shots').createSync(recursive: true);
    await _font('Roboto', ['$mf/Roboto-Regular.ttf', '$mf/Roboto-Medium.ttf', '$mf/Roboto-Bold.ttf']);
    await _font('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']);
    await _font('Inter', ['assets/fonts/Inter-Regular.ttf', 'assets/fonts/Inter-Medium.ttf', 'assets/fonts/Inter-SemiBold.ttf', 'assets/fonts/Inter-Bold.ttf']);
    await _font('Sora', ['assets/fonts/Sora-Medium.ttf', 'assets/fonts/Sora-SemiBold.ttf', 'assets/fonts/Sora-Bold.ttf', 'assets/fonts/Sora-ExtraBold.ttf']);
    await _font('ZuaIcons', ['assets/fonts/ZuaIcons.ttf']);
  });

  testWidgets('screens', (t) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final ch in ['plugins.flutter.io/path_provider', 'flutter.baseflow.com/permissions/methods']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (c) async => '/tmp');
    }
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    await t.runAsync(() => Places.load());
    store.user = {'name': 'Amara Okafor', 'username': 'amara', 'language': 'Yoruba', 'level': 0, 'premium': false};
    await shot(t, _sample(), 'home_light');
    await shot(t, _sample(), 'home_dark', dark: true);
    await shot(t, Scaffold(body: ListView(children: [
      const TopBar(title: Text('Explore')),
      const Padding(padding: EdgeInsets.fromLTRB(20, 6, 20, 10), child: SearchBox(hint: 'Search places, dishes, people', readOnly: true)),
      HeroPager(items: [_place, _dish]),
      const SectionTitle('For you'),
      Mosaic([_place, _dish, _tribe, _vid, _dish, _place]),
    ])), 'explore');
    await shot(t, const Questions(), 'q_goals');
    await shot(t, const AuthScreen(login: false), 'auth_signup');
    await shot(t, const Scaffold(body: GamesScreen()), 'games', dark: true);
    await shot(t, const Scaffold(body: GamesScreen()), 'games_light');
    await shot(t, Scaffold(body: PayScreen(preview: [for (final c in [['Airtime','phone'],['Data','wifi'],['Electricity','bulb'],['Cable TV','tv'],['Internet','globe'],['Water','droplet'],['Education','cap'],['Insurance','shield']]) {'name': c[0], 'icon': c[1], 'hint': ''}])), 'pay');
    await shot(t, const Scaffold(body: LearnScreen()), 'learn', pumps: 4);
    await shot(t, const NuruScreen(standalone: true), 'nuru_voice', pumps: 20);
    await shot(t, const KycIntro(first: true), 'kyc');
    await shot(t, ItemScreen(type: 'food', id: 'b', seed: _dish), 'item', pumps: 4);
  });
}
