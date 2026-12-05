import 'dart:math';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/langs.dart';
import '../core/places.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'place.dart';
import 'posts.dart';
import 'shell.dart';
import 'trips.dart';
import 'nuru.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map? _home;
  final _picks = Places.daily(9);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/home');
      if (mounted) setState(() => _home = r);
    } catch (_) {}
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good Morning' : (h < 17 ? 'Good Afternoon' : 'Good Evening');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final visits = (_home?['visits'] as List?) ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: EdgeInsets.zero, children: [
        _header(context),
        if (_picks.length > 3) Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 0), child: _mosaic(context, visits)),
        SectionTitle('Places to visit', action: 'See all', onAction: () => Shell.of(context)?.go(1)),
        SizedBox(
          height: 250,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _picks.length - 3,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => PlaceCard(place: _picks[i + 3], width: 180),
          ),
        ),
        const GuessGame(),
        SectionTitle('From travellers', action: visits.isEmpty ? null : 'More', onAction: () => Shell.of(context)?.go(1)),
        if (visits.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(26), border: Border.all(color: p.line)),
              child: Row(children: [
                const Text('📸', style: TextStyle(fontSize: 34)),
                const SizedBox(width: 14),
                Expanded(child: Text('Been somewhere beautiful in Africa? Be the first to share it and collect gifts from travellers.', style: TextStyle(color: p.sub, height: 1.4))),
              ]),
            ),
          )
        else
          SizedBox(
            height: 300,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: visits.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => VisitMini(v: visits[i]),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Pill('Share a visit', icon: Icons.add_a_photo_rounded, outline: true, onTap: () => Navigator.of(context).push(fade(const NewPostScreen()))),
        ),
        const SizedBox(height: 130),
      ]),
    );
  }

  /// Rounded header block: greeting, avatar, category row with 3D emoji, and the white search pill.
  Widget _header(BuildContext context) {
    final p = context.p;
    final cats = [
      ['🏠', 'Home', () {}],
      ['🏜️', 'Places', () => Shell.of(context)?.go(1)],
      ['✈️', 'Trips', () => Navigator.of(context).push(fade(const TripsScreen()))],
      ['📚', 'Learn', () => Shell.of(context)?.go(2)],
      ['🍲', 'Food', () => Navigator.of(context).push(fade(const NuruScreen(standalone: true, opening: 'What African dish should I try this week, and how do I make it?')))],
    ];
    return Stack(clipBehavior: Clip.none, children: [
      Container(
        padding: EdgeInsets.fromLTRB(0, MediaQuery.paddingOf(context).top, 0, 40),
        decoration: BoxDecoration(
          color: p.dark ? const Color(0xFF2A2A2A) : Colors.white,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
          boxShadow: p.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 20, offset: const Offset(0, 6))],
        ),
        child: Column(children: [
          TopBar(
            title: ListenableBuilder(
              listenable: store,
              builder: (_, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('👋 ${hellos[store.language] ?? 'Hey'}, ${store.firstName}', style: display(17, italic: true, color: p.sub)),
                Text(_greeting, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: -.8, color: p.text, height: 1.15)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              for (var i = 0; i < cats.length; i++)
                Expanded(
                  child: Press(
                    onTap: cats[i][2] as VoidCallback,
                    child: Column(children: [
                      Text(cats[i][0] as String, style: const TextStyle(fontSize: 26)),
                      const SizedBox(height: 4),
                      Text(cats[i][1] as String, style: TextStyle(fontSize: 12, fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500, color: i == 0 ? p.text : p.sub)),
                      const SizedBox(height: 6),
                      Container(width: 26, height: 3, decoration: BoxDecoration(color: i == 0 ? (p.dark ? Colors.white : Zc.green) : Colors.transparent, borderRadius: BorderRadius.circular(3))),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
      // the white search pill overlaps the bottom edge of the header, as in the video
      Positioned(
        left: 16,
        right: 16,
        bottom: -26,
        child: Press(
          onTap: () => Shell.of(context)?.go(1),
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: p.dark ? null : Border.all(color: p.line), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 16, offset: const Offset(0, 6))]),
            child: const Row(children: [
              Icon(Icons.search_rounded, color: Colors.black87),
              SizedBox(width: 10),
              Expanded(child: Text('Search places, food, people, phrases…', style: TextStyle(color: Colors.black45), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
      ),
    ]);
  }

  /// The interlocking tile mosaic from the video. Each tile is cut to make room for its neighbour.
  Widget _mosaic(BuildContext context, List visits) {
    final p = context.p;
    const g = 8.0;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final lw = (w - g) * .58, rw = w - g - lw;
      const heroH = 240.0, notch = 74.0;
      const rowB = 150.0, rowC = 140.0;
      final hero = _picks[0], trip = _picks[1], people = _picks[2];
      final tileBg = p.dark ? const Color(0xFF2E2E2E) : Colors.white;
      final tileBorder = p.dark ? null : Border.all(color: p.line);
      return SizedBox(
        height: heroH + g + rowB - notch + g + rowC + 10,
        child: Stack(children: [
          // hero image, notched bottom-right
          Positioned(
            left: 0,
            top: 0,
            width: w,
            height: heroH,
            child: Press(
              onTap: () => openPlace(context, hero),
              child: ClipPath(
                clipper: _Notch(cutW: rw + g, cutH: notch + g, r: 28),
                child: Stack(fit: StackFit.expand, children: [
                  Hero(tag: 'place-${hero.id}', child: NetImg(hero.image)),
                  const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54], stops: [.45, 1]))),
                  Positioned(left: 18, bottom: 18, right: rw + 16, child: Headline(hero.name, hero.country, size: 25, color: Colors.white)),
                  const Positioned(right: 16, top: 16, child: Icon(Icons.favorite_rounded, color: Colors.white, size: 26)),
                ]),
              ),
            ),
          ),
          // "715+ places" tile tucked into the hero's notch
          Positioned(
            left: lw + g,
            top: heroH - notch,
            width: rw,
            height: rowB,
            child: Press(
              onTap: () => Shell.of(context)?.go(1),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: tileBg, borderRadius: BorderRadius.circular(26), border: tileBorder),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${Places.all.length}+', style: display(34, color: p.text)),
                  const Spacer(),
                  Headline('Places to', 'explore', size: 20, color: p.text),
                ]),
              ),
            ),
          ),
          // learning check-in, the video's "♥ The Ultimate Rooms Guide" tile
          Positioned(
            left: 0,
            top: heroH + g,
            width: lw,
            height: rowB - notch,
            child: Press(
              onTap: () => Shell.of(context)?.go(2),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(colors: p.dark ? [const Color(0xFF3A3A3A), const Color(0xFF262626)] : [Zc.green, const Color(0xFF1B7A2C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Row(children: [
                  Expanded(
                    child: ListenableBuilder(
                      listenable: store,
                      builder: (_, __) => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('💚 Your ${store.language}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                        Text((_home?['activeDays'] ?? 0) > 0 ? 'keep the streak' : 'lesson today', style: display(19, italic: true, color: Colors.white)),
                      ]),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white70),
                ]),
              ),
            ),
          ),
          // trips tile with a place photo
          Positioned(
            left: 0,
            top: heroH + g + rowB - notch + g,
            width: lw,
            height: rowC,
            child: Press(
              onTap: () => Navigator.of(context).push(fade(NuruScreen(standalone: true, travel: 'flight', place: trip.name, opening: "I'd love to visit ${trip.name} in ${trip.country}!"))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(fit: StackFit.expand, children: [
                  NetImg(trip.image),
                  Container(color: Colors.black.withValues(alpha: .35)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [Icon(Icons.route_rounded, color: Colors.white, size: 20), SizedBox(width: 6), Text('Trips', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600))]),
                      const SizedBox(height: 4),
                      Text('${trip.name} · ${trip.country}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                      const Spacer(),
                      Text('Plan it with Nuru', style: display(19, italic: true, color: Colors.white)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          // travellers tile with avatars, the video's "Guide Call"
          Positioned(
            left: lw + g,
            top: heroH - notch + rowB + g,
            width: rw,
            height: rowC + g,
            child: Press(
              onTap: () => Shell.of(context)?.go(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(fit: StackFit.expand, children: [
                  NetImg(people.image),
                  Container(color: Colors.black.withValues(alpha: .4)),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Travellers', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                      Text(visits.isEmpty ? 'share a visit' : 'been there', style: display(17, italic: true, color: Colors.white)),
                      const Spacer(),
                      SizedBox(
                        height: 30,
                        child: Stack(children: [
                          for (var i = 0; i < min(4, max(visits.length, 1)); i++)
                            Positioned(
                              left: i * 20.0,
                              child: Container(
                                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                                child: visits.isEmpty ? const CircleAvatar(radius: 13, backgroundColor: Zc.leaf, child: Icon(Icons.add, size: 16, color: Colors.white)) : Avatar(visits[i]['ph'], visits[i]['n'] ?? visits[i]['u'] ?? '', size: 26),
                              ),
                            ),
                        ]),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
    });
  }
}

/// A rounded rectangle with a rounded cut-out at the bottom-right corner.
class _Notch extends CustomClipper<Path> {
  final double cutW, cutH, r;
  _Notch({required this.cutW, required this.cutH, required this.r});
  @override
  Path getClip(Size s) {
    final outer = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r)));
    final cut = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width - cutW, s.height - cutH, cutW + r, cutH + r), Radius.circular(r)));
    return Path.combine(PathOperation.difference, outer, cut);
  }

  @override
  bool shouldReclip(covariant _Notch o) => o.cutW != cutW || o.cutH != cutH;
}

/// A small, fun game: guess which country this place is in. Correct answers earn points.
class GuessGame extends StatefulWidget {
  const GuessGame({super.key});
  @override
  State<GuessGame> createState() => _GuessGameState();
}

class _GuessGameState extends State<GuessGame> {
  final _rnd = Random();
  Place? _q;
  List<String> _opts = [];
  String? _picked;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    final pool = Places.all.where((p) => p.photo && p.country.isNotEmpty).toList();
    if (pool.isEmpty) return;
    final q = pool[_rnd.nextInt(pool.length)];
    final others = (Places.countries.where((c) => c != q.country).toList()..shuffle(_rnd)).take(2);
    setState(() {
      _q = q;
      _opts = [q.country, ...others]..shuffle(_rnd);
      _picked = null;
    });
  }

  Future<void> _pick(String c) async {
    if (_picked != null) return;
    setState(() => _picked = c);
    if (c == _q!.country) {
      _streak++;
      try {
        await api.post('/zl/points/earn', {'reason': 'quiz'});
      } catch (_) {}
    } else {
      _streak = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _q;
    if (q == null) return const SizedBox();
    final p = context.p;
    final right = _picked == q.country;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 330,
          child: Stack(fit: StackFit.expand, children: [
            AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: NetImg(q.image, key: ValueKey(q.id))),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent, Colors.black87], stops: [0, .35, 1]))),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Headline('Guess the place', 'Where in Africa?', size: 26, color: Colors.white)),
                  if (_streak > 1) Glass(radius: 20, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), tint: Colors.black26, child: Text('🔥 $_streak', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                ]),
                const Spacer(),
                if (_picked != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(right ? 'Yes! ${q.name} 🎉 +5 points' : "It's ${q.name}, in ${q.country}.", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                for (final o in _opts)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Press(
                      onTap: () => _pick(o),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                        decoration: BoxDecoration(
                          color: _picked == null
                              ? Colors.white.withValues(alpha: .16)
                              : o == q.country
                                  ? Zc.leaf
                                  : (o == _picked ? Zc.danger : Colors.white.withValues(alpha: .1)),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(o, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                if (_picked != null) ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Pill('Learn about it', height: 46, color: Colors.white24, textColor: Colors.white, onTap: () => openPlace(context, q))),
                    const SizedBox(width: 8),
                    Expanded(child: Pill('Next one', height: 46, color: Colors.white, textColor: p.dark ? Colors.black : Zc.green, onTap: _new)),
                  ]),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
