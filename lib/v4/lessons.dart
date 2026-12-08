import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'course_model.dart';
import 'icons.dart';
import 'shell.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});
  @override
  State<LessonsScreen> createState() => _LessonsState();
}

class _LessonsState extends State<LessonsScreen> {
  int _tab = 0;
  static const tabs = [('Lessons', 'play'), ('Practice', 'target'), ('Dictionary', 'dict'), ('Culture', 'drum')];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final c = app.course;
          return SafeArea(
            bottom: false,
            child: ListView(padding: EdgeInsets.only(bottom: navRoom + MediaQuery.of(context).padding.bottom), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 8),
                      Text('Lessons', style: t(32, w: FontWeight.w800, c: Z.forest, ls: -1)),
                      const SizedBox(height: 4),
                      Text('Learn African languages\none lesson at a time.', style: t(14, c: Z.slate, w: FontWeight.w400, h: 1.35)),
                    ]),
                  ),
                  const RoundBtn('bell', dot: true),
                  const SizedBox(width: 8),
                  Tap(onTap: () => ZShell.of(context)?.go(5), child: const MeAvatar(size: 44)),
                ]),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 0), child: _LangRow(onTap: () => pickLanguage(context))),
              Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: _Progress(done: app.done, total: app.total)),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                  itemCount: tabs.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ZChip(tabs[i].$1, icon: tabs[i].$2, on: _tab == i, onTap: () => setState(() => _tab = i)),
                ),
              ),
              if (c == null)
                _Soon(app.language)
              else
                ...switch (_tab) {
                  0 => _lessons(c),
                  1 => [_Practice(c)],
                  2 => [_Dictionary(c)],
                  _ => [_Culture(c)],
                },
            ]),
          );
        },
      );

  List<Widget> _lessons(Course c) {
    var n = 0;
    final out = <Widget>[];
    const unitNames = ['Beginner lessons', 'Everyday basics', 'People & me', 'Food & getting by'];
    for (var u = 0; u < c.units.length; u++) {
      out.add(SectionHead('${unitNames[u % 4]} · Unit ${u + 1}', action: u == 0 ? 'See all' : null));
      for (final l in c.units[u]) {
        final i = n++;
        out.add(_LessonCard(i, l, state: i < app.done ? 2 : (i == app.done ? 1 : 0)));
      }
    }
    return out;
  }
}

class _LangRow extends StatelessWidget {
  final VoidCallback onTap;
  const _LangRow({required this.onTap});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Container(
          height: 54,
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40), border: Border.all(color: Z.border), boxShadow: Z.soft),
          child: Row(children: [
            const ZIcon('globe', size: 20, color: Z.forest),
            const SizedBox(width: 10),
            Text('Choose a language:', style: t(14, w: FontWeight.w500, c: Z.slate)),
            const Spacer(),
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: Z.mintPale, borderRadius: BorderRadius.circular(30)),
              child: Row(children: [
                Text(app.language.flag, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(app.language.name, style: t(14, w: FontWeight.w700)),
                const SizedBox(width: 4),
                const ZIcon('down', size: 16, color: Z.ink, stroke: 2.2),
              ]),
            ),
          ]),
        ),
      );
}

/// Language picker sheet: switching changes the course everywhere.
Future<void> pickLanguage(BuildContext context) => sheet(
      context,
      SizedBox(
        height: MediaQuery.of(context).size.height * .78,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Column(children: [
              Text('What do you want to learn?', style: t(18, w: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Your progress in each language is kept.', style: t(13, c: Z.muted)),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 20), children: [
              for (final l in languages)
                Tap(
                  onTap: l.ready
                      ? () {
                          app.switchLang(l.code);
                          Navigator.pop(context);
                          toast(context, '${hello[l.code] ?? 'Hello'}! You’re now learning ${l.name}');
                        }
                      : null,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: app.lang == l.code ? Z.mintSoft : Colors.white,
                      borderRadius: Z.r16,
                      border: Border.all(color: app.lang == l.code ? Z.forest : Z.border, width: app.lang == l.code ? 1.6 : 1),
                    ),
                    child: Row(children: [
                      Text(l.flag, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l.name, style: t(15, w: FontWeight.w700, c: l.ready ? Z.ink : Z.muted)), Text('${l.native} · ${l.region}', style: t(12, c: Z.muted))])),
                      if (!l.ready) const Tag('Coming soon', bg: Z.bg, fg: Z.muted) else if (app.lang == l.code) const ZIcon('check', size: 20, color: Z.forest, stroke: 2.6),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );

class _Progress extends StatelessWidget {
  final int done, total;
  const _Progress({required this.done, required this.total});
  @override
  Widget build(BuildContext context) {
    final v = total == 0 ? 0.0 : done / total;
    return ClipRRect(
      borderRadius: Z.r24,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF1A8A35)])),
        child: Row(children: [
          _Ring(v),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your learning progress', style: t(15, w: FontWeight.w700, c: Colors.white)),
              const SizedBox(height: 3),
              Text('$done of $total lessons completed', style: t(12.5, c: Colors.white.withValues(alpha: .85))),
              const SizedBox(height: 10),
              Bar(v, fg: Z.lime, bg: Colors.white.withValues(alpha: .22), h: 6),
            ]),
          ),
          Container(width: 1, height: 56, margin: const EdgeInsets.symmetric(horizontal: 12), color: Colors.white24),
          Column(children: [
            const ZIcon('trophy', size: 26, color: Z.sun, stroke: 2),
            const SizedBox(height: 4),
            Text('Keep going!', style: t(11.5, w: FontWeight.w800, c: Z.sun)),
            Text('${app.streak} days', style: t(10.5, c: Colors.white70)),
          ]),
        ]),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double v;
  const _Ring(this.v);
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 66,
        height: 66,
        child: CustomPaint(painter: _RingP(v), child: Center(child: Text('${(v * 100).round()}%', style: t(15, w: FontWeight.w800, c: Colors.white)))),
      );
}

class _RingP extends CustomPainter {
  final double v;
  _RingP(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(4, 4, s.width - 8, s.height - 8);
    c.drawArc(r, 0, math.pi * 2, false, Paint()..color = Colors.white.withValues(alpha: .2)..style = PaintingStyle.stroke..strokeWidth = 7);
    c.drawArc(r, -math.pi / 2, math.pi * 2 * math.max(v, .02), false, Paint()..color = Z.lime..style = PaintingStyle.stroke..strokeWidth = 7..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_RingP o) => o.v != v;
}

class _LessonCard extends StatelessWidget {
  final int i;
  final Lesson l;
  final int state; // 2 done, 1 current, 0 locked
  const _LessonCard(this.i, this.l, {required this.state});
  @override
  Widget build(BuildContext context) {
    final cur = state == 1, done = state == 2, locked = state == 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Tap(
        onTap: locked ? () => toast(context, 'Finish the lesson before to unlock this one', icon: 'lock') : () => go(context, LessonScreen(i, l)),
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cur ? Z.mintPale : Colors.white,
              borderRadius: Z.r20,
              border: Border.all(color: cur ? Z.leaf : Z.border, width: cur ? 1.8 : 1),
              boxShadow: cur ? Z.soft : null,
            ),
            child: Row(children: [
              Opacity(opacity: locked ? .75 : 1, child: Photo(lessonPhotos[i % lessonPhotos.length], w: 96, h: 84, radius: Z.r16, align: const Alignment(0, -.3))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Z.mintSoft, borderRadius: BorderRadius.circular(20)),
                    child: Text('Lesson ${i + 1}', style: t(10.5, w: FontWeight.w700, c: Z.forest)),
                  ),
                  const SizedBox(height: 5),
                  Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(15, w: FontWeight.w800, c: locked ? Z.slate : Z.ink)),
                  const SizedBox(height: 2),
                  Text(l.goal, maxLines: 2, overflow: TextOverflow.ellipsis, style: t(11.5, c: Z.muted, w: FontWeight.w400, h: 1.3)),
                ]),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                child: Column(children: [
                  if (locked) ...[
                    Container(width: 40, height: 40, decoration: const BoxDecoration(color: Z.bg, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('lock', size: 18, color: Z.muted)),
                    const SizedBox(height: 4),
                    Text('Locked', style: t(10.5, c: Z.muted, w: FontWeight.w600)),
                  ] else ...[
                    Container(width: 42, height: 42, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 17, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('${l.mins} min', style: t(10.5, c: Z.muted, w: FontWeight.w600)),
                  ],
                ]),
              ),
              if (cur) const Padding(padding: EdgeInsets.only(left: 2), child: ZIcon('chev', size: 16, color: Z.forest, stroke: 2.4)),
            ]),
          ),
          if (done)
            Positioned(right: -6, top: -6, child: Container(width: 24, height: 24, decoration: BoxDecoration(color: Z.leaf, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.4)), alignment: Alignment.center, child: const ZIcon('check', size: 12, color: Colors.white, stroke: 3))),
        ]),
      ),
    );
  }
}

class _Soon extends StatelessWidget {
  final Lang l;
  const _Soon(this.l);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(30),
        child: Column(children: [
          Text(l.flag, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 10),
          Text('${l.name} is on its way', style: t(18, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Native speakers are recording it now. We’ll tell you the moment it’s ready.', textAlign: TextAlign.center, style: t(13.5, c: Z.muted, h: 1.5)),
        ]),
      );
}

class _Practice extends StatelessWidget {
  final Course c;
  const _Practice(this.c);
  @override
  Widget build(BuildContext context) {
    final quiz = [for (final l in c.lessons) ...l.check].length;
    final words = [for (final l in c.lessons) ...l.vocab].length;
    Widget card(String icon, String title, String sub, Color bg, Color fg, String meta) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: bg, borderRadius: Z.r16), alignment: Alignment.center, child: ZIcon(icon, size: 23, color: fg)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: t(15, w: FontWeight.w700)), const SizedBox(height: 2), Text(sub, style: t(12, c: Z.muted))])),
              Tag(meta, bg: Z.mintSoft, fg: Z.forest),
            ]),
          ),
        );
    return Column(children: [
      const SizedBox(height: 10),
      card('mic', 'Speak with Nuru', 'Say it out loud, Nuru listens', Z.mintSoft, Z.forest, '5 min'),
      card('headset', 'Listening', 'Five real voices, pick the meaning', const Color(0xFFE8F1FC), Z.sky, '4 min'),
      card('copy', 'Flashcards', '$words words from your course', const Color(0xFFFFF3DC), const Color(0xFFB66A00), '$words'),
      card('target', 'Mastery check', '$quiz questions from your lessons', const Color(0xFFFDECE7), Z.coral, '$quiz'),
    ]);
  }
}

class _Dictionary extends StatelessWidget {
  final Course c;
  const _Dictionary(this.c);
  @override
  Widget build(BuildContext context) {
    final words = [for (final l in c.lessons) ...l.vocab];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(children: [
        SearchBox('Search ${c.name} or English', filter: false),
        const SizedBox(height: 12),
        for (final w in words.take(40))
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(w.text, style: t(15.5, w: FontWeight.w800)),
                  if (w.say.isNotEmpty) Text(w.say, style: t(11.5, c: Z.leaf, w: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(w.meaning, style: t(12.5, c: Z.slate)),
                ]),
              ),
              Container(width: 36, height: 36, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('wave', size: 17, color: Z.forest)),
            ]),
          ),
      ]),
    );
  }
}

class _Culture extends StatelessWidget {
  final Course c;
  const _Culture(this.c);
  @override
  Widget build(BuildContext context) {
    final notes = [for (final (i, l) in c.lessons.indexed) if (l.culture.isNotEmpty) (i, l)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(children: [
        for (final n in notes.take(8))
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Photo(lessonPhotos[n.$1 % lessonPhotos.length], w: 92, h: 116, radius: const BorderRadius.horizontal(left: Radius.circular(20))),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n.$2.title, style: t(14, w: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(n.$2.culture, maxLines: 4, overflow: TextOverflow.ellipsis, style: t(12.5, c: Z.slate, w: FontWeight.w400, h: 1.4)),
                  ]),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- lesson

class LessonScreen extends StatefulWidget {
  final int index;
  final Lesson l;
  const LessonScreen(this.index, this.l, {super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int? _pick;
  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    final q = l.check.isNotEmpty ? l.check.first : null;
    final options = q == null ? <String>[] : ([q.b, ...l.vocab.map((w) => w.text).where((x) => x != q.b).take(2)]..shuffle(math.Random(widget.index)));
    return Scaffold(
      backgroundColor: Z.bg,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: ZButton('Finish lesson', icon: 'check', onTap: () {
            if (app.done <= widget.index) app.set(() => app.done = widget.index + 1);
            Navigator.pop(context);
            toast(context, 'Lesson done. +20 XP 🎉', icon: 'spark');
          }),
        ),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
          TopTitle('Lesson ${widget.index + 1}', trailing: const RoundBtn('headset')),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Photo(lessonPhotos[widget.index % lessonPhotos.length], h: 170, w: double.infinity, radius: Z.r24, align: const Alignment(0, -.3)),
              const SizedBox(height: 16),
              Text(l.title, style: t(26, w: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(l.goal, style: t(14, c: Z.slate)),
              const SizedBox(height: 20),
              Text('Words', style: t(17, w: FontWeight.w800)),
              const SizedBox(height: 10),
            ]),
          ),
          for (final w in l.vocab)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
                child: Row(children: [
                  Container(width: 40, height: 40, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 15, color: Colors.white)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(w.text, style: t(16, w: FontWeight.w800)), Text(w.meaning, style: t(12.5, c: Z.slate)), if (w.say.isNotEmpty) Text(w.say, style: t(11, c: Z.leaf))])),
                ]),
              ),
            ),
          if (l.dialogue.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 10), child: Text('Conversation', style: t(17, w: FontWeight.w800))),
            for (final (i, d) in l.dialogue.indexed)
              Align(
                alignment: i.isEven ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  constraints: const BoxConstraints(maxWidth: 290),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: i.isEven ? Colors.white : Z.mintSoft, borderRadius: Z.r16, border: Border.all(color: Z.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.a, style: t(14.5, w: FontWeight.w700)), Text(d.b, style: t(12, c: Z.muted))]),
                ),
              ),
          ],
          if (l.culture.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF8E8), borderRadius: Z.r20),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const ZIcon('drum', size: 22, color: Color(0xFFB66A00)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.culture, style: t(13, c: Z.slate, w: FontWeight.w400, h: 1.5))),
                ]),
              ),
            ),
          if (q != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 10), child: Text('Quick check', style: t(17, w: FontWeight.w800))),
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: Text(q.a, style: t(14.5, w: FontWeight.w600))),
            for (final (i, o) in options.indexed)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Tap(
                  onTap: () => setState(() => _pick = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _pick == i ? (o == q.b ? Z.mintSoft : const Color(0xFFFDECE7)) : Colors.white,
                      borderRadius: Z.r16,
                      border: Border.all(color: _pick == i ? (o == q.b ? Z.leaf : Z.coral) : Z.border, width: _pick == i ? 1.6 : 1),
                    ),
                    child: Row(children: [Expanded(child: Text(o, style: t(14.5, w: FontWeight.w600))), if (_pick == i) ZIcon(o == q.b ? 'check' : 'close', size: 18, color: o == q.b ? Z.leaf : Z.coral, stroke: 2.4)]),
                  ),
                ),
              ),
          ],
        ]),
      ),
    );
  }
}
