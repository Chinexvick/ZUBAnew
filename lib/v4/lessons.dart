import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'art.dart';
import 'icons.dart';
import 'shell.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Mock course data, shaped like content/swa/A0.json (4 units × 3 lessons).
class _L {
  final String title, words, mins;
  final int state; // 2 done, 1 current, 0 locked
  const _L(this.title, this.words, this.mins, this.state);
}

class _U {
  final String title, sub, photo;
  final List<_L> lessons;
  const _U(this.title, this.sub, this.photo, this.lessons);
}

const _units = [
  _U('Hello & names', 'Greet anyone, from a friend to an elder', 'family.jpg', [
    _L('Greetings', 'Habari · Mambo · Shikamoo', '6 min', 2),
    _L('Your name', 'Jina lako nani?', '5 min', 1),
    _L('Polite words', 'Asante · Samahani · Pole', '6 min', 0),
  ]),
  _U('Numbers & questions', 'Count, ask where, ask what', 'boutique.jpg', [
    _L('Numbers 1 to 10', 'moja … kumi', '5 min', 0),
    _L('Question words', 'Unatoka wapi?', '6 min', 0),
    _L('Everyday things', 'nina · sina', '6 min', 0),
  ]),
  _U('Family & me', 'Introduce the people you love', 'tailors.jpg', [
    _L('Family', 'mama yangu · baba yako', '6 min', 0),
    _L('I, you, we', 'mimi · wewe · sisi', '5 min', 0),
    _L('About me', 'nina miaka…', '7 min', 0),
  ]),
  _U('Food & getting by', 'Order, bargain and say goodbye', 'fruits.jpg', [
    _L('Food and drink', 'chai · ugali · samaki', '6 min', 0),
    _L('Asking for things', 'Bei gani?', '7 min', 0),
    _L('Time of day and goodbyes', 'Kwa heri · Tutaonana', '6 min', 0),
  ]),
];

const _langs = ['Swahili', 'Yorùbá', 'Hausa', 'isiZulu', 'Afrikaans', 'English', 'Français'];

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});
  @override
  State<LessonsScreen> createState() => _LessonsState();
}

class _LessonsState extends State<LessonsScreen> {
  int _lang = 0, _tab = 0;

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                Expanded(child: Text('Learn', style: t(28, w: FontWeight.w800))),
                _LangPill(_langs[_lang]),
                const SizedBox(width: 8),
                const RoundBtn('bell', dot: true),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 62,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                itemCount: _langs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ZChip(_langs[i], on: i == _lang, onTap: () => setState(() => _lang = i)),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(20, 6, 20, 0), child: _Progress())),
          SliverPersistentHeader(pinned: true, delegate: _TabsBar(_tab, (i) => setState(() => _tab = i))),
          ...switch (_tab) {
            0 => _lessonSlivers(),
            1 => [const SliverToBoxAdapter(child: _Practice())],
            2 => [const SliverToBoxAdapter(child: _Dictionary())],
            _ => [const SliverToBoxAdapter(child: _Culture())],
          },
          const SliverToBoxAdapter(child: SizedBox(height: navRoom)),
        ]),
      );

  List<Widget> _lessonSlivers() => [
        for (var u = 0; u < _units.length; u++) ...[
          SliverToBoxAdapter(child: _UnitHead(u, _units[u])),
          SliverList.list(children: [for (var l = 0; l < _units[u].lessons.length; l++) _LessonRow(u, l, _units[u].lessons[l], last: l == _units[u].lessons.length - 1)]),
        ],
      ];
}

class _LangPill extends StatelessWidget {
  final String lang;
  const _LangPill(this.lang);
  @override
  Widget build(BuildContext context) => Container(
        height: 44,
        padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border)),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(lang.substring(0, 2).toUpperCase(), style: t(11, w: FontWeight.w800, c: Z.forest)),
          ),
          const SizedBox(width: 6),
          Text('A0', style: t(13, w: FontWeight.w700)),
          const SizedBox(width: 2),
          const ZIcon('down', size: 16, color: Z.muted, stroke: 2),
        ]),
      );
}

class _Progress extends StatelessWidget {
  const _Progress();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF178032)])),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(right: -40, top: -40, bottom: -40, child: SizedBox(width: 200, child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .07))))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('SWAHILI · A0', style: t(10.5, w: FontWeight.w800, c: Z.lime, ls: 1)),
                    const SizedBox(height: 6),
                    Text('First steps', style: t(22, w: FontWeight.w800, c: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Next: Your name · 5 min', style: t(13, c: Colors.white.withValues(alpha: .8), w: FontWeight.w400)),
                  ]),
                ),
                const _Ring(1 / 12),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                _stat('flame', '12', 'day streak'),
                _stat('spark', '340', 'XP'),
                _stat('clock', '48', 'minutes'),
              ]),
              const SizedBox(height: 16),
              Container(
                height: 46,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                alignment: Alignment.center,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const ZIcon('play', size: 15, color: Z.forest),
                  const SizedBox(width: 8),
                  Text('Continue lesson', style: t(14, w: FontWeight.w700, c: Z.forest)),
                ]),
              ),
            ]),
          ]),
        ),
      );

  Widget _stat(String icon, String v, String label) => Expanded(
        child: Row(children: [
          Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), shape: BoxShape.circle), alignment: Alignment.center, child: ZIcon(icon, size: 15, color: Z.lime)),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v, style: t(14, w: FontWeight.w800, c: Colors.white)),
            Text(label, style: t(10.5, c: Colors.white70, w: FontWeight.w400)),
          ]),
        ]),
      );
}

class _Ring extends StatelessWidget {
  final double v;
  const _Ring(this.v);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 62,
        height: 62,
        child: CustomPaint(
          painter: _RingP(v),
          child: Center(child: Text('${(v * 100).round()}%', style: t(14, w: FontWeight.w800, c: Colors.white))),
        ),
      );
}

class _RingP extends CustomPainter {
  final double v;
  _RingP(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(3, 3, s.width - 6, s.height - 6);
    c.drawArc(r, 0, math.pi * 2, false, Paint()..color = Colors.white.withValues(alpha: .18)..style = PaintingStyle.stroke..strokeWidth = 6);
    c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()..color = Z.lime..style = PaintingStyle.stroke..strokeWidth = 6..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_RingP o) => o.v != v;
}

class _TabsBar extends SliverPersistentHeaderDelegate {
  final int tab;
  final ValueChanged<int> onTap;
  _TabsBar(this.tab, this.onTap);
  static const names = ['Lessons', 'Practice', 'Dictionary', 'Culture'];
  @override
  double get minExtent => 68;
  @override
  double get maxExtent => 68;
  @override
  bool shouldRebuild(_TabsBar o) => o.tab != tab;
  @override
  Widget build(BuildContext context, double shrink, bool overlaps) => Container(
        color: Z.bg,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border)),
          child: Row(children: [
            for (var i = 0; i < names.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == tab ? Z.forest : Colors.transparent, borderRadius: BorderRadius.circular(30)),
                    child: Text(names[i], style: t(12.5, w: FontWeight.w700, c: i == tab ? Colors.white : Z.muted)),
                  ),
                ),
              ),
          ]),
        ),
      );
}

class _UnitHead extends StatelessWidget {
  final int i;
  final _U u;
  const _UnitHead(this.i, this.u);
  @override
  Widget build(BuildContext context) {
    final done = u.lessons.where((l) => l.state == 2).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Row(children: [
        Photo(u.photo, w: 54, h: 54, radius: Z.r16),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('UNIT ${i + 1}', style: t(10.5, w: FontWeight.w800, c: Z.leaf, ls: 1)),
            const SizedBox(height: 2),
            Text(u.title, style: t(17, w: FontWeight.w700)),
            Text(u.sub, style: t(12, c: Z.muted, w: FontWeight.w400)),
          ]),
        ),
        Text('$done/${u.lessons.length}', style: t(13, w: FontWeight.w700, c: done > 0 ? Z.leaf : Z.muted)),
      ]),
    );
  }
}

class _LessonRow extends StatelessWidget {
  final int u, l;
  final _L lesson;
  final bool last;
  const _LessonRow(this.u, this.l, this.lesson, {this.last = false});
  @override
  Widget build(BuildContext context) {
    final cur = lesson.state == 1, done = lesson.state == 2, locked = lesson.state == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // timeline
          SizedBox(
            width: 54,
            child: Column(children: [
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.only(top: 20),
                decoration: BoxDecoration(
                  color: done ? Z.leaf : (cur ? Z.lime : Colors.white),
                  shape: BoxShape.circle,
                  border: Border.all(color: done ? Z.leaf : (cur ? Z.forest : Z.border), width: cur ? 2 : 1.2),
                ),
                alignment: Alignment.center,
                child: done
                    ? const ZIcon('check', size: 17, color: Colors.white, stroke: 2.6)
                    : locked
                        ? const ZIcon('lock', size: 15, color: Z.muted)
                        : Text('${l + 1}', style: t(13, w: FontWeight.w800, c: Z.forest)),
              ),
              if (!last) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: done ? Z.leaf : Z.border)),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: Z.r20,
                  border: Border.all(color: cur ? Z.forest : Z.border, width: cur ? 1.6 : 1),
                  boxShadow: cur ? Z.soft : null,
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Lesson ${l + 1}', style: t(11, w: FontWeight.w700, c: Z.muted)),
                      const SizedBox(height: 2),
                      Text(lesson.title, style: t(15, w: FontWeight.w700, c: locked ? Z.slate : Z.ink)),
                      const SizedBox(height: 4),
                      Text(lesson.words, style: t(12.5, c: Z.leaf, w: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Row(children: [
                        const ZIcon('clock', size: 13, color: Z.muted),
                        const SizedBox(width: 4),
                        Text(lesson.mins, style: t(11.5, c: Z.muted, w: FontWeight.w500)),
                        const SizedBox(width: 12),
                        const ZIcon('headset', size: 13, color: Z.muted),
                        const SizedBox(width: 4),
                        Text('5 voices', style: t(11.5, c: Z.muted, w: FontWeight.w500)),
                      ]),
                    ]),
                  ),
                  if (cur)
                    Container(width: 44, height: 44, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 18, color: Colors.white))
                  else if (done)
                    Text('100%', style: t(12, w: FontWeight.w800, c: Z.leaf)),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------------- other tabs ----------------

class _Practice extends StatelessWidget {
  const _Practice();
  @override
  Widget build(BuildContext context) {
    Widget card(String icon, String title, String sub, Color bg, Color fg, String meta) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
            child: Row(children: [
              Container(width: 50, height: 50, decoration: BoxDecoration(color: bg, borderRadius: Z.r16), alignment: Alignment.center, child: ZIcon(icon, size: 24, color: fg)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: t(15, w: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(sub, style: t(12.5, c: Z.muted, w: FontWeight.w400)),
                ]),
              ),
              Tag(meta, bg: Z.mintSoft, fg: Z.forest),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(children: [
        card('mic', 'Speaking drill', 'Say it, Nuru checks your sounds', Z.mintSoft, Z.forest, '5 min'),
        card('headset', 'Listening', 'Hear 5 native voices, pick the meaning', const Color(0xFFE8F1FC), Z.sky, '4 min'),
        card('copy', 'Flashcards', '18 words due for review', const Color(0xFFFFF3DC), const Color(0xFFB66A00), '18'),
        card('target', 'Placement test', 'Skip what you already know', const Color(0xFFFDECE7), Z.coral, '8 min'),
      ]),
    );
  }
}

class _Dictionary extends StatelessWidget {
  const _Dictionary();
  static const words = [
    ('Habari', 'News · how are you?', 'ha-BAH-ree'),
    ('Asante', 'Thank you', 'ah-SAHN-teh'),
    ('Karibu', 'Welcome · you’re welcome', 'kah-REE-boo'),
    ('Pole', 'Sorry (sympathy)', 'POH-leh'),
    ('Rafiki', 'Friend', 'rah-FEE-kee'),
    ('Chakula', 'Food', 'chah-KOO-lah'),
  ];
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Column(children: [
          const SearchBox('Search Swahili or English', filter: false),
          const SizedBox(height: 14),
          for (final w in words)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(w.$1, style: t(16, w: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Text(w.$3, style: t(11.5, c: Z.muted, w: FontWeight.w400)),
                    ]),
                    const SizedBox(height: 3),
                    Text(w.$2, style: t(13, c: Z.slate, w: FontWeight.w400)),
                  ]),
                ),
                Container(width: 38, height: 38, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('wave', size: 18, color: Z.forest)),
              ]),
            ),
        ]),
      );
}

class _Culture extends StatelessWidget {
  const _Culture();
  @override
  Widget build(BuildContext context) {
    Widget card(String img, String tag, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Photo(img, h: 150, w: double.infinity, radius: const BorderRadius.vertical(top: Radius.circular(20)), align: const Alignment(0, -.3)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tag(tag, bg: Z.mintSoft, fg: Z.forest),
                  const SizedBox(height: 8),
                  Text(title, style: t(16, w: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(body, style: t(13, c: Z.slate, w: FontWeight.w400, h: 1.45)),
                ]),
              ),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(children: [
        card('elder.jpg', 'Respect', 'Shikamoo, for elders', 'In Tanzania you greet elders with Shikamoo. They answer Marahaba: a small exchange that carries a lot of respect.'),
        card('fruits.jpg', 'Food', 'Ugali and chai', 'Ugali is eaten with the right hand alongside stew or greens. Chai usually comes with milk, sugar and spices.'),
        card('boutique.jpg', 'Markets', 'Friendly bargaining', 'Bargaining is expected at open markets. Keep it warm and good-humoured; shop prices are fixed.'),
      ]),
    );
  }
}
