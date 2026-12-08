import 'package:flutter/material.dart';
import 'icons.dart';
import 'shell.dart';
import 'tokens.dart';
import 'widgets.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends State<ExploreScreen> {
  int _cat = 0;
  static const cats = [('All', 'globe'), ('Places', 'pin'), ('Food', 'heart'), ('Music', 'drum'), ('History', 'book'), ('Festivals', 'spark')];

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ListView(
      padding: const EdgeInsets.only(bottom: navRoom),
      children: [
        // hero
        SizedBox(
          height: 330 + top,
          child: Stack(children: [
            const Positioned.fill(bottom: 26, child: Photo('stonetown.jpg', radius: BorderRadius.vertical(bottom: Radius.circular(32)), align: Alignment(0, .2))),
            Positioned.fill(
              bottom: 26,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFF0B1930).withValues(alpha: .55), const Color(0x000B1930), const Color(0xFF0B1930).withValues(alpha: .75)], stops: const [0, .4, 1]),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: top + 10,
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: .3))),
                  child: Row(children: [
                    const ZIcon('pin', size: 15, color: Colors.white),
                    const SizedBox(width: 5),
                    Text('Lagos, Nigeria', style: t(12.5, w: FontWeight.w600, c: Colors.white)),
                    const SizedBox(width: 2),
                    const ZIcon('down', size: 14, color: Colors.white, stroke: 2),
                  ]),
                ),
                const Spacer(),
                RoundBtn('bell', bg: Colors.white.withValues(alpha: .92)),
              ]),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 82,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Explore Africa', style: t(13, w: FontWeight.w700, c: Z.lime, ls: .5)),
                const SizedBox(height: 6),
                Text('Learn the language,\nthen live the place.', style: t(27, w: FontWeight.w800, c: Colors.white, h: 1.12)),
              ]),
            ),
            const Positioned(left: 20, right: 20, bottom: 0, child: _ShadowSearch()),
          ]),
        ),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ZChip(cats[i].$1, icon: cats[i].$2, on: i == _cat, onTap: () => setState(() => _cat = i)),
          ),
        ),
        const SectionHead('Featured places'),
        SizedBox(
          height: 270,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: const [
              _Featured('zanzibar.jpg', 'Nungwi Beach', 'Zanzibar, Tanzania', 'Swahili', '4.9', '“Karibu sana!”'),
              _Featured('capetown.jpg', 'Table Mountain', 'Cape Town, South Africa', 'isiZulu', '4.8', '“Sawubona!”'),
              _Featured('simien.jpg', 'Simien Mountains', 'Amhara, Ethiopia', 'Amharic', '4.7', '“Selam!”'),
            ],
          ),
        ),
        const SectionHead('Popular this week'),
        const _Popular('amboseli.jpg', 'Amboseli safari', 'Kenya · Elephants under Kilimanjaro', '4.9', '2.1k'),
        const _Popular('zanzi_sunset.jpg', 'Sunset at the pier', 'Zanzibar · Golden hour, dhows', '4.8', '1.6k'),
        const _Popular('boutique.jpg', 'Ankara & tailoring', 'Lagos · Fabric markets', '4.7', '980'),
        const SectionHead('Explore by interest', action: null),
        const _Interests(),
        const Padding(padding: EdgeInsets.fromLTRB(20, 24, 20, 0), child: _Promo()),
      ],
    );
  }
}

class _ShadowSearch extends StatelessWidget {
  const _ShadowSearch();
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(borderRadius: Z.r16, boxShadow: Z.lift),
        child: const SearchBox('Where do you want to go?'),
      );
}

class _Featured extends StatelessWidget {
  final String img, name, where, lang, rating, hello;
  const _Featured(this.img, this.name, this.where, this.lang, this.rating, this.hello);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 14),
        child: Tap(
          child: Container(
            width: 250,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(children: [
                Photo(img, w: 234, h: 168, radius: Z.r20),
                Positioned(left: 10, top: 10, child: Tag(rating, icon: 'star')),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
                    decoration: BoxDecoration(color: Z.forest.withValues(alpha: .92), borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      const ZIcon('wave', size: 13, color: Z.lime, stroke: 2),
                      const SizedBox(width: 5),
                      Text(hello, style: t(11.5, w: FontWeight.w700, c: Colors.white)),
                    ]),
                  ),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: t(15.5, w: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Row(children: [
                        const ZIcon('pin', size: 12, color: Z.muted),
                        const SizedBox(width: 3),
                        Flexible(child: Text(where, style: t(12, c: Z.muted, w: FontWeight.w400), overflow: TextOverflow.ellipsis)),
                      ]),
                    ]),
                  ),
                  Tag(lang, bg: Z.mintSoft, fg: Z.forest),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class _Popular extends StatelessWidget {
  final String img, title, sub, rating, saves;
  const _Popular(this.img, this.title, this.sub, this.rating, this.saves);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
          child: Row(children: [
            Photo(img, w: 78, h: 78, radius: Z.r16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t(15, w: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(sub, style: t(12, c: Z.muted, w: FontWeight.w400), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(children: [
                  const ZIcon('star', size: 13, color: Z.sun),
                  const SizedBox(width: 3),
                  Text(rating, style: t(12, w: FontWeight.w700)),
                  const SizedBox(width: 10),
                  const ZIcon('heart', size: 13, color: Z.muted),
                  const SizedBox(width: 3),
                  Text(saves, style: t(12, c: Z.muted)),
                ]),
              ]),
            ),
            Container(width: 36, height: 36, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('chev', size: 17, color: Z.forest, stroke: 2.2)),
            const SizedBox(width: 6),
          ]),
        ),
      );
}

class _Interests extends StatelessWidget {
  const _Interests();
  @override
  Widget build(BuildContext context) {
    Widget tile(String img, String label, String count, {double h = 150}) => Tap(
          child: SizedBox(
            height: h,
            child: Stack(fit: StackFit.expand, children: [
              Photo(img, radius: Z.r20),
              DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r20, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xCC0B1930)], stops: [.4, 1]))),
              Positioned(
                left: 12,
                bottom: 12,
                right: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: t(15, w: FontWeight.w700, c: Colors.white)),
                  Text(count, style: t(11.5, c: Colors.white70, w: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(children: [tile('fruits.jpg', 'Food & markets', '42 guides', h: 214), const SizedBox(height: 12), tile('drums.jpg', 'Music & rhythm', '28 playlists', h: 130)])),
        const SizedBox(width: 12),
        Expanded(child: Column(children: [tile('amboseli.jpg', 'Wildlife', '35 parks', h: 130), const SizedBox(height: 12), tile('elder.jpg', 'People & stories', '60 stories', h: 214)])),
      ]),
    );
  }
}

class _Promo extends StatelessWidget {
  const _Promo();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          height: 140,
          color: Z.lime,
          child: Stack(children: [
            const Positioned(right: 0, top: 0, bottom: 0, width: 150, child: Photo('w_selfie.jpg', radius: BorderRadius.zero, align: Alignment(.25, 0))),
            Positioned(
              right: 110,
              top: 0,
              bottom: 0,
              width: 60,
              child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Z.lime, Color(0x00CAFFD2)]))),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('TRAVEL PACK', style: t(10.5, w: FontWeight.w800, c: Z.forest, ls: 1)),
                const SizedBox(height: 6),
                SizedBox(width: 180, child: Text('100 phrases for your first trip', style: t(18, w: FontWeight.w800, c: Z.navy, h: 1.2))),
                const Spacer(),
                Row(children: [
                  Text('Free this week', style: t(13, w: FontWeight.w700, c: Z.forest)),
                  const SizedBox(width: 4),
                  const ZIcon('arrowr', size: 16, color: Z.forest, stroke: 2),
                ]),
              ]),
            ),
          ]),
        ),
      );
}
