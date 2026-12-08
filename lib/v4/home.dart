import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'bills.dart';
import 'icons.dart';
import 'shell.dart';
import 'tokens.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: navRoom),
        children: [
          const _Header(),
          const Padding(padding: EdgeInsets.fromLTRB(20, 18, 20, 0), child: _Greeting()),
          const Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 0), child: SearchBox('Search lessons, words, places…')),
          const SizedBox(height: 18),
          const _Banners(),
          const Padding(padding: EdgeInsets.fromLTRB(20, 18, 20, 0), child: _VerifyCard()),
          const SectionHead('Learning hub', action: null),
          const _Hub(),
          const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 0), child: _NuruBuddy()),
          const SectionHead('Quick pay'),
          const _QuickPay(),
          const SectionHead('Popular destinations'),
          SizedBox(
            height: 236,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: const [
                _Place('zanzibar.jpg', 'Zanzibar', 'Tanzania', 'Swahili', '4.9'),
                _Place('capetown.jpg', 'Cape Town', 'South Africa', 'Zulu · Afrikaans', '4.8'),
                _Place('amboseli.jpg', 'Amboseli', 'Kenya', 'Swahili', '4.9'),
                _Place('simien.jpg', 'Simien Mountains', 'Ethiopia', 'Amharic', '4.7'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Z.glow, Z.forest])),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(child: SizedBox(width: 40, height: 40, child: Transform.scale(scale: 3.2, alignment: const Alignment(-.04, -.72), child: Image.asset('assets/photos/avatar.jpg', fit: BoxFit.cover)))),
            ),
          ),
          const Spacer(),
          Image.asset('assets/img/logo.png', width: 26),
          const SizedBox(width: 7),
          Text('ZuaLingo', style: t(19, w: FontWeight.w800, c: Z.forest, ls: -.6)),
          const Spacer(),
          const RoundBtn('chat'),
          const SizedBox(width: 8),
          const RoundBtn('bell', dot: true),
        ]),
      );
}

class _Greeting extends StatelessWidget {
  const _Greeting();
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Habari, Amara 👋', style: t(24, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Your 10-minute Swahili lesson is ready.', style: t(14, c: Z.muted, w: FontWeight.w400)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 11, 6),
          decoration: BoxDecoration(color: const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(30)),
          child: Row(children: [
            const ZIcon('flame', size: 17, color: Color(0xFFF08A24)),
            const SizedBox(width: 3),
            Text('12', style: t(14, w: FontWeight.w800, c: const Color(0xFFB45A06))),
          ]),
        ),
      ]);
}

// ---------------- banners ----------------

class _Banners extends StatefulWidget {
  const _Banners();
  @override
  State<_Banners> createState() => _BannersState();
}

class _BannersState extends State<_Banners> {
  final _c = PageController(viewportFraction: .9);
  int _i = 0;
  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
          height: 196,
          child: PageView(
            controller: _c,
            padEnds: false,
            onPageChanged: (i) => setState(() => _i = i),
            children: const [
              Padding(padding: EdgeInsets.only(left: 20, right: 6), child: _SpeakBanner()),
              Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: _NuruBanner()),
              Padding(padding: EdgeInsets.only(left: 6, right: 20), child: _TripBanner()),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 0; k < 3; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: k == _i ? 22 : 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: k == _i ? Z.forest : Z.mint, borderRadius: BorderRadius.circular(7)),
            ),
        ]),
      ]);
}

/// Floating speech bubble used on banners.
class _Bubble extends StatelessWidget {
  final String text;
  final String lang;
  final bool dark;
  const _Bubble(this.text, this.lang, {this.dark = false});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(4)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 7),
            color: dark ? Z.forest.withValues(alpha: .9) : Colors.white.withValues(alpha: .92),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(text, style: t(12.5, w: FontWeight.w800, c: dark ? Colors.white : Z.ink)),
              Text(lang, style: t(9.5, w: FontWeight.w600, c: dark ? Z.lime : Z.leaf)),
            ]),
          ),
        ),
      );
}

class _SpeakBanner extends StatelessWidget {
  const _SpeakBanner();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF167A2C)])),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .07)))),
            Positioned(right: -30, bottom: -60, child: Container(width: 210, height: 210, decoration: BoxDecoration(shape: BoxShape.circle, color: Z.mint.withValues(alpha: .95)))),
            Positioned(right: 2, bottom: -6, child: Image.asset('assets/photos/w_headphones_cut.png', height: 196)),
            const Positioned(right: 104, top: 16, child: _Bubble('Jambo!', 'Swahili')),
            const Positioned(right: 8, bottom: 22, child: _Bubble('Ẹ kú àárọ̀', 'Yorùbá', dark: true)),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 0, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Z.lime, borderRadius: BorderRadius.circular(20)),
                  child: Text('20+ LANGUAGES', style: t(9.5, w: FontWeight.w800, c: Z.forest, ls: .8)),
                ),
                const SizedBox(height: 10),
                Text('Speak like\na local.', style: t(23, w: FontWeight.w800, c: Colors.white, h: 1.08)),
                const SizedBox(height: 6),
                SizedBox(width: 120, child: Text('Real voices from across Africa', style: t(12, c: Colors.white.withValues(alpha: .8), w: FontWeight.w400))),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 26, height: 26, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 13, color: Colors.white)),
                    const SizedBox(width: 8),
                    Text('Start free', style: t(13, w: FontWeight.w700, c: Z.forest)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      );
}

class _NuruBanner extends StatelessWidget {
  const _NuruBanner();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          color: Z.lime,
          child: Stack(children: [
            Positioned(right: -50, top: -50, child: Container(width: 230, height: 230, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .55)))),
            Positioned(right: 0, bottom: -8, child: Image.asset('assets/photos/m_headphones_cut.png', height: 192)),
            Positioned(
              right: 112,
              bottom: 22,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, boxShadow: Z.soft),
                child: const WaveBars(n: 11, h: 16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 0, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const ZIcon('nuru.f', size: 16, color: Z.forest, cut: Z.lime),
                  const SizedBox(width: 5),
                  Text('NURU LIVE', style: t(10, w: FontWeight.w800, c: Z.forest, ls: .8)),
                ]),
                const SizedBox(height: 8),
                Text('Talk it out,\nout loud.', style: t(24, w: FontWeight.w800, c: Z.navy, h: 1.08)),
                const SizedBox(height: 6),
                SizedBox(width: 160, child: Text('Practise real conversations with your AI buddy.', style: t(12, c: Z.slate, w: FontWeight.w400))),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(30)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const ZIcon('mic', size: 15, color: Colors.white, stroke: 2),
                    const SizedBox(width: 6),
                    Text('Talk now', style: t(13, w: FontWeight.w700, c: Colors.white)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      );
}

class _TripBanner extends StatelessWidget {
  const _TripBanner();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Stack(fit: StackFit.expand, children: [
          const Photo('zanzibar.jpg', radius: BorderRadius.zero, align: Alignment(.4, 0)),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xE60B1930), Color(0x000B1930)], stops: [.0, .75]))),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tag('Trip prep', bg: Z.lime, fg: Z.forest),
              const SizedBox(height: 10),
              Text('Zanzibar in\n7 days?', style: t(24, w: FontWeight.w800, c: Colors.white, h: 1.08)),
              const SizedBox(height: 6),
              Text('Travel Swahili: greet, order, bargain.', style: t(12, c: Colors.white70, w: FontWeight.w400)),
              const Spacer(),
              Row(children: [
                Text('Get the pack', style: t(13, w: FontWeight.w700, c: Colors.white)),
                const SizedBox(width: 4),
                const ZIcon('arrowr', size: 16, color: Colors.white, stroke: 2),
              ]),
            ]),
          ),
        ]),
      );
}

// ---------------- verify ----------------

class _VerifyCard extends StatelessWidget {
  const _VerifyCard();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(color: Z.mintSoft, borderRadius: Z.r16),
            alignment: Alignment.center,
            child: const ZIcon('shield', size: 24, color: Z.forest),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Verify your identity', style: t(14.5, w: FontWeight.w700)),
              const SizedBox(height: 3),
              Text('Unlock bills, rewards and payouts', style: t(12, c: Z.muted, w: FontWeight.w400)),
              const SizedBox(height: 8),
              Row(children: [
                const Expanded(child: Bar(.66)),
                const SizedBox(width: 8),
                Text('2 of 3', style: t(11, w: FontWeight.w700, c: Z.leaf)),
              ]),
            ]),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(30)),
            child: Text('Verify', style: t(12.5, w: FontWeight.w700, c: Colors.white)),
          ),
        ]),
      );
}

// ---------------- hub ----------------

class _Hub extends StatelessWidget {
  const _Hub();
  @override
  Widget build(BuildContext context) {
    final go = ZShell.of(context)?.go;
    Widget tile(String icon, String title, String sub, Color bg, Color fg, {VoidCallback? onTap, String? photo}) => Expanded(
          child: Tap(
            onTap: onTap,
            child: Container(
              height: 132,
              decoration: BoxDecoration(color: bg, borderRadius: Z.r20),
              child: Stack(children: [
                if (photo != null)
                  Positioned(right: -10, top: -10, child: Opacity(opacity: .95, child: Photo(photo, w: 78, h: 78, radius: const BorderRadius.all(Radius.circular(40))))),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 38, height: 38, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), alignment: Alignment.center, child: ZIcon(icon, size: 20, color: fg)),
                    const Spacer(),
                    Text(title, style: t(15, w: FontWeight.w700)),
                    const SizedBox(height: 2),
                    SizedBox(width: photo == null ? null : 92, child: Text(sub, maxLines: 2, style: t(11.5, c: Z.slate, w: FontWeight.w400, h: 1.3))),
                  ]),
                ),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        Row(children: [
          tile('learn', 'Lessons', 'Unit 1 · 2 of 3', Z.mintSoft, Z.forest, onTap: () => go?.call(3), photo: 'family.jpg'),
          const SizedBox(width: 12),
          tile('games', 'Games', 'Word rush, quizzes', const Color(0xFFFFF3DC), const Color(0xFFB66A00), onTap: () => go?.call(4), photo: 'friends.jpg'),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          tile('dict', 'Dictionary', '12k words, with audio', const Color(0xFFE8F1FC), Z.sky),
          const SizedBox(width: 12),
          tile('drum', 'Culture', 'Food, music, history', const Color(0xFFFDECE7), Z.coral, photo: 'elder.jpg'),
        ]),
      ]),
    );
  }
}

// ---------------- nuru buddy ----------------

class _NuruBuddy extends StatelessWidget {
  const _NuruBuddy();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => ZShell.of(context)?.go(2),
        child: ClipRRect(
          borderRadius: Z.r24,
          child: Container(
            height: 150,
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1930), Color(0xFF123A35)])),
            child: Stack(children: [
              Positioned(right: -20, top: -30, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Z.glow.withValues(alpha: .45), Z.glow.withValues(alpha: 0)])))),
              const Positioned(right: 18, top: 26, child: NuruFace(size: 104)),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Meet Nuru', style: t(12, w: FontWeight.w700, c: Z.glow, ls: .4)),
                  const SizedBox(height: 4),
                  SizedBox(width: 190, child: Text('Your language buddy who never gets tired of you', style: t(17, w: FontWeight.w700, c: Colors.white, h: 1.25))),
                  const Spacer(),
                  Row(children: [
                    Container(width: 34, height: 34, decoration: const BoxDecoration(color: Z.glow, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('mic', size: 17, color: Z.navy, stroke: 2)),
                    const SizedBox(width: 10),
                    Text('“Hey Nuru, teach me Zulu”', style: t(12.5, c: Colors.white70, w: FontWeight.w500)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      );
}

// ---------------- quick pay ----------------

class _QuickPay extends StatelessWidget {
  const _QuickPay();
  @override
  Widget build(BuildContext context) {
    Widget item(String icon, String label, Color c) => Expanded(
          child: Tap(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BillsScreen())),
            child: Column(children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
                alignment: Alignment.center,
                child: ZIcon(icon, size: 24, color: c),
              ),
              const SizedBox(height: 7),
              Text(label, style: t(12, w: FontWeight.w600, c: Z.slate)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(children: [
        item('phone', 'Airtime', Z.forest),
        item('wifi', 'Data', Z.sky),
        item('bolt', 'Power', const Color(0xFFE59A0B)),
        item('tv', 'Cable TV', Z.coral),
      ]),
    );
  }
}

// ---------------- places ----------------

class _Place extends StatelessWidget {
  final String img, name, country, lang, rating;
  const _Place(this.img, this.name, this.country, this.lang, this.rating);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Tap(
          child: SizedBox(
            width: 172,
            child: Stack(children: [
              Photo(img, w: 172, h: 236, radius: Z.r20),
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r20, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xD90B1930)], stops: [.45, 1])))),
              Positioned(left: 10, top: 10, child: Tag(rating, icon: 'star')),
              Positioned(
                right: 10,
                top: 10,
                child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('heart', size: 16)),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: t(16, w: FontWeight.w700, c: Colors.white)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const ZIcon('pin', size: 12, color: Colors.white70),
                    const SizedBox(width: 3),
                    Text(country, style: t(11.5, c: Colors.white70, w: FontWeight.w400)),
                  ]),
                  const SizedBox(height: 8),
                  Tag(lang, bg: Z.lime, fg: Z.forest, icon: 'translate'),
                ]),
              ),
            ]),
          ),
        ),
      );
}
