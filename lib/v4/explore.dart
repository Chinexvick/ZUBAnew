import 'package:flutter/material.dart';
import 'extras.dart';
import 'icons.dart';
import 'shell.dart';
import 'social.dart';
import 'tokens.dart';
import 'widgets.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends State<ExploreScreen> {
  int _cat = 0;
  static const cats = [('Places', 'pin'), ('Culture', 'drum'), ('Food', 'pot'), ('Nature', 'globe'), ('Classes', 'learn'), ('More', 'more')];

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ListView(
      padding: EdgeInsets.only(bottom: navRoom + MediaQuery.of(context).padding.bottom),
      children: [
        // header with a landmark fading into the page, like the reference
        SizedBox(
          height: 196 + top,
          child: Stack(children: [
            Positioned(
              right: 0,
              top: 0,
              width: 250,
              height: 196 + top,
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(colors: [Colors.transparent, Colors.black], stops: [0, .45]).createShader(r),
                blendMode: BlendMode.dstIn,
                child: ShaderMask(
                  shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black, Colors.transparent], stops: [.55, 1]).createShader(r),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset('assets/photos/sphinx.jpg', fit: BoxFit.cover, alignment: const Alignment(-.2, 0)),
                ),
              ),
            ),
            Positioned(
              right: 20,
              top: top + 10,
              child: Row(children: [const RoundBtn('bell', dot: true), const SizedBox(width: 8), Tap(onTap: () => ZShell.of(context)?.go(5), child: const MeAvatar(size: 44))]),
            ),
            Positioned(
              left: 20,
              bottom: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Explore', style: t(34, w: FontWeight.w800, c: Z.navy, ls: -1)),
                const SizedBox(height: 4),
                SizedBox(width: 220, child: Text('Discover the real Africa: its people, places, food and culture.', style: t(13.5, c: Z.slate, w: FontWeight.w400, h: 1.4))),
              ]),
            ),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(20, 6, 20, 0), child: Tap(onTap: () => go(context, const SearchScreen()), child: const IgnorePointer(child: SearchBox('Search places, people or topics…')))),
        SizedBox(
          height: 60,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ZChip(cats[i].$1, icon: cats[i].$2, on: i == _cat, onTap: () => setState(() => _cat = i)),
          ),
        ),
        const SectionHead('Featured places'),
        SizedBox(
          height: 200,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: const [
              _Featured('pyramids.jpg', 'Pyramids of Giza', 'Giza, Egypt', 'The last wonder still standing', 'Arabic'),
              _Featured('capetown.jpg', 'Table Mountain', 'Cape Town, South Africa', 'Where clouds set the table', 'isiZulu'),
              _Featured('zanzibar.jpg', 'Nungwi Beach', 'Zanzibar, Tanzania', 'Turquoise, slow and kind', 'Swahili'),
            ],
          ),
        ),
        const SectionHead('Popular this week'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: const [
            _Mini('amboseli.jpg', 'Amboseli', 'Elephant country', 'Swahili'),
            SizedBox(width: 10),
            _Mini('simien.jpg', 'Simien', 'Roof of Africa', 'Amharic'),
            SizedBox(width: 10),
            _Mini('citadel.jpg', 'Old Cairo', 'A city of minarets', 'Arabic'),
          ]),
        ),
        const SectionHead('Learn to cook'),
        SizedBox(
          height: 228,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [for (final c in cookClasses) _ClassCard(c)],
          ),
        ),
        const SectionHead('Learn something new'),
        SizedBox(
          height: 228,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [for (final c in skillClasses) _ClassCard(c)],
          ),
        ),
        const SectionHead('Explore by interest', action: null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            _interest(context, 'flight', 'Travel', () => go(context, const FlightsScreen())),
            _interest(context, 'film', 'Movies', () => go(context, const MoviesScreen())),
            _interest(context, 'pot', 'Food &\nrecipes', () {}),
            _interest(context, 'drum', 'Music &\nculture', () {}),
            _interest(context, 'scroll', 'History', () {}),
          ]),
        ),
        const Padding(padding: EdgeInsets.fromLTRB(20, 24, 20, 0), child: _Promo()),
      ],
    );
  }

  Widget _interest(BuildContext context, String icon, String label, VoidCallback onTap) => Expanded(
        child: Tap(
          onTap: onTap,
          child: Container(
            height: 96,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: Z.mintSoft, borderRadius: Z.r20),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              ZIcon(icon, size: 24, color: Z.forest),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: t(11.5, w: FontWeight.w700, h: 1.2)),
            ]),
          ),
        ),
      );
}

class _Featured extends StatelessWidget {
  final String img, name, where, sub, lang;
  const _Featured(this.img, this.name, this.where, this.sub, this.lang);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Tap(
          onTap: () => go(context, PlaceScreen(img: img, name: name, country: where, lang: lang)),
          child: SizedBox(
            width: 250,
            child: Stack(fit: StackFit.expand, children: [
              Photo(img, radius: Z.r24),
              DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r24, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xD90B1930)], stops: [.4, 1]))),
              Positioned(right: 12, top: 12, child: Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .25), shape: BoxShape.circle, border: Border.all(color: Colors.white54)), alignment: Alignment.center, child: const ZIcon('heart', size: 17, color: Colors.white))),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [const ZIcon('pin', size: 12, color: Colors.white), const SizedBox(width: 3), Flexible(child: Text(where, overflow: TextOverflow.ellipsis, style: t(11.5, c: Colors.white, w: FontWeight.w500)))]),
                      const SizedBox(height: 3),
                      Text(name, style: t(18, w: FontWeight.w800, c: Colors.white)),
                      Text(sub, style: t(11.5, c: Colors.white70)),
                    ]),
                  ),
                  Container(width: 34, height: 34, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('chev', size: 17, color: Z.forest, stroke: 2.4)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class _Mini extends StatelessWidget {
  final String img, name, sub, lang;
  const _Mini(this.img, this.name, this.sub, this.lang);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Tap(
          onTap: () => go(context, PlaceScreen(img: img, name: name, country: sub, lang: lang)),
          child: SizedBox(
            height: 140,
            child: Stack(fit: StackFit.expand, children: [
              Photo(img, radius: Z.r20),
              DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r20, gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xCC0B1930)], stops: [.4, 1]))),
              Positioned(right: 8, top: 8, child: const ZIcon('heart', size: 18, color: Colors.white)),
              Positioned(left: 10, bottom: 10, right: 8, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: t(13.5, w: FontWeight.w700, c: Colors.white)), Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(10.5, c: Colors.white70))])),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- classes

class Cls {
  final String img, title, chef, chefPhoto, mins, level, lang;
  final List<(String, String)> words; // local word, meaning
  final List<String> steps;
  const Cls(this.img, this.title, this.chef, this.chefPhoto, this.mins, this.level, this.lang, this.words, this.steps);
}

const cookClasses = [
  Cls('rice.jpg', 'Sunday jollof, Mama’s way', 'Nia Adeyemi', 'cook1.jpg', '45 min', 'Easy', 'Yorùbá', [('ìrẹsì', 'rice'), ('tòmátì', 'tomato'), ('ata', 'pepper'), ('àlùbọ́sà', 'onion')], [
    'Blend tomatoes, red peppers, scotch bonnet and half an onion until smooth.',
    'Fry the other half onion in oil, add tomato paste and fry until it darkens.',
    'Pour in the blend and cook it down for 20 minutes, stirring now and then.',
    'Season with thyme, curry, bay leaf and stock, then add washed rice.',
    'Cover tightly, cook on low heat. Let the bottom “burn” a little: that’s the party taste.',
  ]),
  Cls('plantain.jpg', 'Dodo, done right', 'Zainab Bello', 'streetfood.jpg', '15 min', 'Easy', 'Hausa', [('ayaba', 'plantain'), ('mai', 'oil'), ('gishiri', 'salt')], [
    'Pick plantains with black spots; they are sweeter.',
    'Peel and slice on a slant, about 1 cm thick.',
    'Fry in hot oil until golden on both sides, then rest on paper.',
  ]),
  Cls('cook2.jpg', 'From market to pot', 'Amina Kariuki', 'beachattire.jpg', '30 min', 'Medium', 'Swahili', [('sokoni', 'at the market'), ('mboga', 'vegetables'), ('bei gani?', 'how much?')], [
    'Greet the seller first: “Habari!”',
    'Ask “Bei gani?” and bargain with a smile.',
    'Wash, chop and cook your sukuma wiki with onion and tomato.',
  ]),
  Cls('kitchenkid.jpg', 'Cooking with kids', 'Thandi Nkosi', 'attire2.jpg', '25 min', 'Easy', 'isiZulu', [('ukudla', 'food'), ('amanzi', 'water')], ['Wash hands together.', 'Let the little ones stir.', 'Taste and say “Kumnandi!” (it’s delicious).']),
];

const skillClasses = [
  Cls('dance.jpg', 'Azonto in 10 minutes', 'Kofi Mensah', 'm_phone.jpg', '10 min', 'Easy', 'Twi', [('sa', 'dance'), ('ahosepɛ', 'joy')], ['Bend your knees, relax your shoulders.', 'Step side to side on the beat.', 'Add the arm moves. Smile. That’s Azonto.']),
  Cls('tailors.jpg', 'Sew your first ankara top', 'The Lagos Girls', 'selfie4.jpg', '60 min', 'Medium', 'Yorùbá', [('aṣọ', 'cloth'), ('abẹ́rẹ́', 'needle')], ['Choose and wash your ankara.', 'Cut the pattern.', 'Sew, try on, adjust, celebrate.']),
  Cls('drums.jpg', 'Talking drum basics', 'Tunde Akin', 'turban.jpg', '20 min', 'Easy', 'Yorùbá', [('dùndún', 'talking drum'), ('ìlù', 'drum')], ['Hold the drum under your arm.', 'Squeeze to bend the pitch.', 'Copy the greeting rhythm: “Ẹ kú àárọ̀”.']),
  Cls('attire1.jpg', 'Tie a gele in 5 steps', 'Zainab Bello', 'streetfood.jpg', '12 min', 'Medium', 'Hausa', [('ɗankwali', 'head tie')], ['Fold the gele lengthwise.', 'Wrap from the back.', 'Pleat, tuck and shape the crown.']),
];

class _ClassCard extends StatelessWidget {
  final Cls c;
  const _ClassCard(this.c);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Tap(
          onTap: () => go(context, ClassScreen(c)),
          child: SizedBox(
            width: 196,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(children: [
                Photo(c.img, w: 196, h: 140, radius: Z.r20),
                Positioned.fill(child: Center(child: Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 18, color: Z.forest)))),
                Positioned(left: 8, top: 8, child: Tag(c.mins, icon: 'clock')),
                Positioned(right: 8, top: 8, child: Tag(c.lang, bg: Z.lime, fg: Z.forest)),
              ]),
              const SizedBox(height: 8),
              Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(14.5, w: FontWeight.w700)),
              const SizedBox(height: 5),
              Row(children: [
                PicAvatar(c.chefPhoto, size: 22),
                const SizedBox(width: 6),
                Expanded(child: Text(c.chef, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(12, c: Z.muted))),
                Text(c.level, style: t(11.5, w: FontWeight.w700, c: Z.leaf)),
              ]),
            ]),
          ),
        ),
      );
}

class ClassScreen extends StatelessWidget {
  final Cls c;
  const ClassScreen(this.c, {super.key});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: Z.bg,
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: ZButton('Start the class', icon: 'play', onTap: () {}))),
      body: ListView(padding: EdgeInsets.zero, children: [
        SizedBox(
          height: 300,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/photos/${c.img}', fit: BoxFit.cover),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000), Color(0xB30B1930)], stops: [0, .45, 1]))),
            Positioned(left: 16, top: top + 8, child: RoundBtn('back', onTap: () => Navigator.pop(context))),
            Positioned(right: 16, top: top + 8, child: const RoundBtn('share')),
            Center(child: Container(width: 70, height: 70, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 30, color: Z.forest))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.title, style: t(24, w: FontWeight.w800, h: 1.2)),
            const SizedBox(height: 10),
            Row(children: [
              PicAvatar(c.chefPhoto, size: 34),
              const SizedBox(width: 8),
              Expanded(child: Text(c.chef, style: t(14, w: FontWeight.w700))),
              FollowBtn(people.entries.firstWhere((e) => e.value.name == c.chef, orElse: () => people.entries.first).key),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _stat('clock', c.mins, 'time'),
              _stat('target', c.level, 'level'),
              _stat('translate', c.lang, 'taught in'),
            ]),
            const SizedBox(height: 22),
            Text('Words you’ll learn', style: t(17, w: FontWeight.w800)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final w in c.words)
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 7, 12, 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const ZIcon('wave', size: 15, color: Z.forest, stroke: 2.2),
                    const SizedBox(width: 6),
                    Text(w.$1, style: t(14, w: FontWeight.w800, c: Z.forest)),
                    Text('  ${w.$2}', style: t(12.5, c: Z.muted)),
                  ]),
                ),
            ]),
            const SizedBox(height: 22),
            Text('Step by step', style: t(17, w: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final (i, s) in c.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 28, height: 28, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: Text('${i + 1}', style: t(12.5, w: FontWeight.w800, c: Z.forest))),
                  const SizedBox(width: 12),
                  Expanded(child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(s, style: t(14, c: Z.slate, w: FontWeight.w400, h: 1.5)))),
                ]),
              ),
            const SizedBox(height: 20),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String icon, String v, String l) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ZIcon(icon, size: 18, color: Z.forest), const SizedBox(height: 6), Text(v, style: t(14, w: FontWeight.w800)), Text(l, style: t(11, c: Z.muted))]),
        ),
      );
}

class _Promo extends StatelessWidget {
  const _Promo();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          height: 124,
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0D5318), Color(0xFF1A8A35)])),
          child: Stack(children: [
            const Positioned(right: 0, top: 0, bottom: 0, width: 150, child: Photo('w_selfie.jpg', radius: BorderRadius.zero, align: Alignment(.25, 0))),
            const Positioned(right: 100, top: 0, bottom: 0, width: 70, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF167A2E), Color(0x00167A2E)])))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Explore Africa with Zualingo', style: t(16, w: FontWeight.w800, c: Colors.white)),
                const SizedBox(height: 3),
                Text('Learn. Discover. Connect.', style: t(12, c: Colors.white70)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Z.sun, borderRadius: BorderRadius.circular(30)),
                  child: Text('Start now  →', style: t(12, w: FontWeight.w800, c: Z.navy)),
                ),
              ]),
            ),
          ]),
        ),
      );
}
