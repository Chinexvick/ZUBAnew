import 'dart:ui';
import 'package:flutter/material.dart';
import 'art.dart';
import 'bills.dart';
import 'course_model.dart';
import 'extras.dart';
import 'icons.dart';
import 'shell.dart';
import 'social.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.only(bottom: navRoom + MediaQuery.of(context).padding.bottom),
        children: [
          const _Header(),
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: Tap(onTap: () => go(context, const SearchScreen()), child: const IgnorePointer(child: SearchBox('Search places, words, people…')))),
          const SizedBox(height: 8),
          const _Banners(),
          const Padding(padding: EdgeInsets.fromLTRB(20, 14, 20, 0), child: _VerifyCard()),
          const SectionHead('Your learning hub', action: null),
          const _Hub(),
          const Padding(padding: EdgeInsets.fromLTRB(20, 22, 20, 0), child: _NuruBuddy()),
          SectionHead('Quick pay', onAction: () => go(context, const BillsScreen())),
          const _QuickPay(),
          SectionHead('Popular destinations', onAction: () => ZShell.of(context)?.go(1)),
          SizedBox(
            height: 200,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: const [
                _Place('zanzibar.jpg', 'Zanzibar', 'Tanzania', 'Swahili', '4.9'),
                _Place('capetown.jpg', 'Cape Town', 'South Africa', 'isiZulu', '4.8'),
                _Place('pyramids.jpg', 'Giza', 'Egypt', 'Arabic', '4.9'),
                _Place('amboseli.jpg', 'Amboseli', 'Kenya', 'Swahili', '4.9'),
                _Place('simien.jpg', 'Simien', 'Ethiopia', 'Amharic', '4.7'),
              ],
            ),
          ),
          const MomentsFeed(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(children: [
            Tap(onTap: () => ZShell.of(context)?.go(5), child: const MeAvatar(size: 44, ring: true)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${hello[app.lang] ?? 'Hello'}, ${app.name.split(' ').first} 👋', maxLines: 1, overflow: TextOverflow.ellipsis, style: t(19, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Row(children: [
                  const ZIcon('flame', size: 14, color: Color(0xFFF08A24)),
                  const SizedBox(width: 3),
                  Text('${app.streak}-day streak · keep it warm', style: t(12.5, c: Z.muted, w: FontWeight.w500)),
                ]),
              ]),
            ),
            RoundBtn('chat', onTap: () => go(context, const MessagesScreen())),
            const SizedBox(width: 8),
            RoundBtn('bell', dot: true, onTap: () => go(context, const NotificationsScreen())),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- banners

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
          height: 168,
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
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 0; k < 3; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: k == _i ? 20 : 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: k == _i ? Z.forest : Z.mint, borderRadius: BorderRadius.circular(6)),
            ),
        ]),
      ]);
}

const _cardTop = 34.0; // people "pop out" above the card by this much

class _Bubble extends StatelessWidget {
  final String text, lang;
  final bool dark;
  const _Bubble(this.text, this.lang, {this.dark = false});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12), bottomLeft: Radius.circular(12), bottomRight: Radius.circular(3)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
            color: dark ? Z.navy.withValues(alpha: .88) : Colors.white.withValues(alpha: .94),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(text, style: t(12, w: FontWeight.w800, c: dark ? Colors.white : Z.ink)),
              Text(lang, style: t(9, w: FontWeight.w600, c: dark ? Z.lime : Z.leaf)),
            ]),
          ),
        ),
      );
}

Widget _pill(String label, {String? icon, bool light = true}) => Container(
      padding: EdgeInsets.fromLTRB(icon == null ? 12 : 4, 4, 12, 4),
      decoration: BoxDecoration(color: light ? Colors.white : Z.forest, borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Container(width: 22, height: 22, decoration: BoxDecoration(color: light ? Z.forest : Z.lime, shape: BoxShape.circle), alignment: Alignment.center, child: ZIcon(icon, size: 11, color: light ? Colors.white : Z.forest, stroke: 2.4)),
          const SizedBox(width: 6),
        ],
        Text(label, style: t(12, w: FontWeight.w700, c: light ? Z.forest : Colors.white)),
      ]),
    );

class _SpeakBanner extends StatelessWidget {
  const _SpeakBanner();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => ZShell.of(context)?.go(3),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            top: _cardTop,
            child: ClipRRect(
              borderRadius: Z.r24,
              child: Container(
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF1A8A35)])),
                child: Stack(children: [
                  Positioned.fill(child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .07)))),
                  Positioned(right: -24, bottom: -70, child: Container(width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle, color: Z.mint.withValues(alpha: .95)))),
                ]),
              ),
            ),
          ),
          Positioned(right: 18, bottom: 0, child: Image.asset('assets/photos/w_headphones_cut.png', height: 166)),
          const Positioned(right: 122, top: 46, child: _Bubble('Jambo!', 'Swahili')),
          const Positioned(right: 6, bottom: 16, child: _Bubble('Ẹ kú àárọ̀', 'Yorùbá', dark: true)),
          Positioned(
            left: 16,
            top: _cardTop + 16,
            bottom: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('20+ AFRICAN LANGUAGES', style: t(9, w: FontWeight.w800, c: Z.lime, ls: .9)),
              const SizedBox(height: 5),
              Text('Speak like a local', style: t(19, w: FontWeight.w800, c: Colors.white)),
              const SizedBox(height: 3),
              Text('Real voices. Real accents.', style: t(11.5, c: Colors.white.withValues(alpha: .8), w: FontWeight.w400)),
              const Spacer(),
              _pill('Start free', icon: 'play'),
            ]),
          ),
        ]),
      );
}

class _NuruBanner extends StatelessWidget {
  const _NuruBanner();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => ZShell.of(context)?.go(2),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            top: _cardTop,
            child: ClipRRect(
              borderRadius: Z.r24,
              child: Container(
                color: Z.lime,
                child: Stack(children: [
                  Positioned(right: -40, top: -60, child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .6)))),
                ]),
              ),
            ),
          ),
          Positioned(right: 16, bottom: 0, child: Image.asset('assets/photos/m_headphones_cut.png', height: 164)),
          Positioned(
            right: 126,
            bottom: 18,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r12, boxShadow: Z.soft),
              child: const WaveBars(n: 10, h: 14),
            ),
          ),
          Positioned(
            left: 16,
            top: _cardTop + 16,
            bottom: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const ZIcon('nuru.f', size: 13, color: Z.forest, cut: Z.lime),
                const SizedBox(width: 4),
                Text('NURU LIVE', style: t(9, w: FontWeight.w800, c: Z.forest, ls: .9)),
              ]),
              const SizedBox(height: 5),
              Text('Talk it out, out loud', style: t(19, w: FontWeight.w800, c: Z.navy)),
              const SizedBox(height: 3),
              Text('Your buddy never gets tired.', style: t(11.5, c: Z.slate, w: FontWeight.w400)),
              const Spacer(),
              _pill('Talk now', icon: 'mic', light: false),
            ]),
          ),
        ]),
      );
}

class _TripBanner extends StatelessWidget {
  const _TripBanner();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => go(context, const FlightsScreen()),
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            top: _cardTop,
            child: ClipRRect(
              borderRadius: Z.r24,
              child: Stack(fit: StackFit.expand, children: [
                const Photo('zanzibar.jpg', radius: BorderRadius.zero, align: Alignment(.5, .2)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xE60B1930), Color(0x000B1930)], stops: [.05, .8]))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('TRIP PREP', style: t(9, w: FontWeight.w800, c: Z.lime, ls: .9)),
                    const SizedBox(height: 5),
                    Text('Zanzibar in 7 days?', style: t(19, w: FontWeight.w800, c: Colors.white)),
                    const SizedBox(height: 3),
                    Text('Greet, order, bargain. Then fly.', style: t(11.5, c: Colors.white70, w: FontWeight.w400)),
                    const Spacer(),
                    _pill('Plan with Nuru', icon: 'flight'),
                  ]),
                ),
              ]),
            ),
          ),
          // boarding pass that pops out of the card
          Positioned(
            right: 14,
            top: 6,
            child: Transform.rotate(
              angle: .06,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, boxShadow: Z.lift),
                child: Row(children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('LOS', style: t(15, w: FontWeight.w800)), Text('Lagos', style: t(9, c: Z.muted))]),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: ZIcon('flight', size: 18, color: Z.leaf)),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('ZNZ', style: t(15, w: FontWeight.w800)), Text('Zanzibar', style: t(9, c: Z.muted))]),
                ]),
              ),
            ),
          ),
        ]),
      );
}

// ---------------------------------------------------------------- verify

class _VerifyCard extends StatelessWidget {
  const _VerifyCard();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => go(context, const VerifyScreen()),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: const BoxDecoration(color: Z.mintSoft, borderRadius: Z.r12), alignment: Alignment.center, child: const ZIcon('shield', size: 22, color: Z.forest)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Verify your ID', style: t(14, w: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Get a verified badge, gifts and bills · 2 minutes', style: t(11.5, c: Z.muted, w: FontWeight.w400)),
              ]),
            ),
            const ZIcon('chev', size: 18, color: Z.forest, stroke: 2.2),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- hub

class _Hub extends StatelessWidget {
  const _Hub();
  @override
  Widget build(BuildContext context) {
    Widget tile(String icon, String label, Color bg, Color fg, VoidCallback onTap) => Expanded(
          child: Tap(
            onTap: onTap,
            child: Container(
              height: 92,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(color: bg, borderRadius: Z.r20),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 42, height: 42, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), alignment: Alignment.center, child: ZIcon(icon, size: 21, color: fg)),
                const SizedBox(height: 8),
                Text(label, style: t(12.5, w: FontWeight.w700)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Row(children: [
        tile('learn', 'Learn', Z.mintSoft, Z.forest, () => ZShell.of(context)?.go(3)),
        tile('flight', 'Flights', const Color(0xFFE8F1FC), Z.sky, () => go(context, const FlightsScreen())),
        tile('people', 'Ask locals', const Color(0xFFFFF3DC), const Color(0xFFB66A00), () => go(context, const AskLocalsScreen())),
        tile('film', 'Movies', const Color(0xFFFDECE7), Z.coral, () => go(context, const MoviesScreen())),
      ]),
    );
  }
}

// ---------------------------------------------------------------- nuru buddy

class _NuruBuddy extends StatelessWidget {
  const _NuruBuddy();
  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => ZShell.of(context)?.go(2),
        child: ClipRRect(
          borderRadius: Z.r24,
          child: Container(
            height: 136,
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1930), Color(0xFF123A35)])),
            child: Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 6, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Z.glow.withValues(alpha: .18), borderRadius: BorderRadius.circular(20)),
                      child: Text('POWERED BY NURU AI', style: t(8.5, w: FontWeight.w800, c: Z.glow, ls: .8)),
                    ),
                    const SizedBox(height: 8),
                    Text('Your travel & language buddy', style: t(15.5, w: FontWeight.w700, c: Colors.white, h: 1.25)),
                    const Spacer(),
                    Row(children: [
                      Container(width: 28, height: 28, decoration: const BoxDecoration(color: Z.glow, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('mic', size: 14, color: Z.navy, stroke: 2.2)),
                      const SizedBox(width: 8),
                      Flexible(child: Text('“Teach me Zulu for my trip”', overflow: TextOverflow.ellipsis, style: t(11.5, c: Colors.white70))),
                    ]),
                  ]),
                ),
              ),
              SizedBox(
                width: 132,
                child: Stack(alignment: Alignment.center, children: [
                  Container(width: 112, height: 112, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Z.glow.withValues(alpha: .18)))),
                  Container(width: 86, height: 86, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Z.glow.withValues(alpha: .28)))),
                  const NuruFace(size: 70, glow: .7),
                ]),
              ),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- quick pay

class _QuickPay extends StatelessWidget {
  const _QuickPay();
  @override
  Widget build(BuildContext context) {
    Widget item(String icon, String label, Color c, Color bg) => Expanded(
          child: Tap(
            onTap: () => go(context, const BillsScreen()),
            child: Column(children: [
              Container(width: 54, height: 54, decoration: BoxDecoration(color: bg, borderRadius: Z.r20), alignment: Alignment.center, child: ZIcon(icon, size: 23, color: c)),
              const SizedBox(height: 7),
              Text(label, style: t(12, w: FontWeight.w600, c: Z.slate)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(children: [
        item('phone', 'Airtime', Z.forest, Z.mintSoft),
        item('wifi', 'Data', Z.sky, const Color(0xFFE8F1FC)),
        item('bolt', 'Power', const Color(0xFFD38A00), const Color(0xFFFFF3DC)),
        item('tv', 'Cable TV', Z.coral, const Color(0xFFFDECE7)),
        item('wallet', 'Wallet', const Color(0xFF6B5BD2), const Color(0xFFEEEBFB)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- places

class _Place extends StatelessWidget {
  final String img, name, country, lang, rating;
  const _Place(this.img, this.name, this.country, this.lang, this.rating);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Tap(
          onTap: () => go(context, PlaceScreen(img: img, name: name, country: country, lang: lang)),
          child: SizedBox(
            width: 146,
            child: Stack(children: [
              Photo(img, w: 146, h: 200, radius: Z.r20),
              Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r20, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xD90B1930)], stops: [.45, 1])))),
              Positioned(left: 8, top: 8, child: Tag(rating, icon: 'star')),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: t(15, w: FontWeight.w700, c: Colors.white)),
                  Row(children: [const ZIcon('pin', size: 11, color: Colors.white70), const SizedBox(width: 3), Text(country, style: t(11, c: Colors.white70, w: FontWeight.w400))]),
                  const SizedBox(height: 6),
                  Tag(lang, bg: Z.lime, fg: Z.forest, icon: 'translate'),
                ]),
              ),
            ]),
          ),
        ),
      );
}
