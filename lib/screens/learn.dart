import 'dart:convert';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/langs.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/nuru_bot.dart';
import 'nuru.dart';
import 'premium.dart';
import 'settings.dart';
import 'shell.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});
  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  int _stage = -1;
  int _points = 0;

  @override
  void initState() {
    super.initState();
    _stage = store.level.clamp(0, 4);
    api.get('/zl/points').then((r) => mounted ? setState(() => _points = r['balance'] ?? 0) : null).catchError((_) => null);
  }

  Set<String> get _done => ((store.prefs['done'] as List?) ?? []).cast<String>().toSet();

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final lang = store.language;
        final done = _done;
        final total = done.where((k) => k.startsWith('$lang:')).length;
        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 120), children: [
            TopBar(
              title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Learn', style: TextStyle(color: p.sub, fontSize: 14, fontWeight: FontWeight.w500)),
                Press(
                  onTap: () => Navigator.of(context).push(fade(const LanguageSettings())),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(lang, style: display(34, color: p.text)),
                    Icon(Icons.keyboard_arrow_down_rounded, color: p.sub),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(children: [
                _stat(context, '⭐', '$_points', 'points'),
                const SizedBox(width: 10),
                _stat(context, '📚', '$total', 'lessons done'),
                const SizedBox(width: 10),
                _stat(context, '🗣️', hellos[lang] ?? 'Hi', 'say hello'),
              ]),
            ),
            // practise speaking with Nuru
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Press(
                onTap: () => Navigator.of(context).push(fade(NuruScreen(standalone: true, language: lang, opening: 'Can we practise $lang together? Start simple, please!'))),
                child: Container(
                  height: 128,
                  decoration: BoxDecoration(color: const Color(0xFF121712), borderRadius: BorderRadius.circular(28)),
                  child: Stack(clipBehavior: Clip.none, children: [
                    const Positioned(right: 4, top: 0, bottom: 0, child: IgnorePointer(child: NuruBot(size: 170, emotion: 'wink', aura: false, dark: true))),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 120, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Talk with Nuru', style: display(26, italic: true, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('Speak $lang out loud. Nuru answers, gently corrects you, and cheers you on.', style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.35)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            SizedBox(
              height: 62,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                scrollDirection: Axis.horizontal,
                itemCount: stages.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Chip2('${i >= premiumFrom && !store.premium ? '🔒 ' : ''}${stages[i]}', on: _stage == i, onTap: () => setState(() => _stage = i)),
              ),
            ),
            if (_stage >= premiumFrom && !store.premium)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Press(
                  onTap: () => Navigator.of(context).push(fade(const PremiumScreen())),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF5B301), Color(0xFFFF8A3D)]), borderRadius: BorderRadius.circular(22)),
                    child: const Row(children: [
                      Text('👑', style: TextStyle(fontSize: 26)),
                      SizedBox(width: 12),
                      Expanded(child: Text('Intermediate and above are part of Premium. From \$4 a month.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                      Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            // the path of units
            for (var u = 0; u < stageTopics[_stage].length; u++) _unit(context, lang, u, done),
          ]),
        );
      },
    );
  }

  Widget _stat(BuildContext context, String e, String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          decoration: BoxDecoration(color: context.p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: context.p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(22, color: context.p.text)),
            Text(l, style: TextStyle(color: context.p.sub, fontSize: 11.5)),
          ]),
        ),
      );

  Widget _unit(BuildContext context, String lang, int u, Set<String> done) {
    final p = context.p;
    final key = '$lang:$_stage:$u';
    final isDone = done.contains(key);
    final locked = _stage >= premiumFrom && !store.premium;
    final offset = sin(u * 1.1) * 60;
    return Padding(
      padding: EdgeInsets.fromLTRB(20 + max(0, offset), 14, 20 + max(0, -offset), 0),
      child: Press(
        onTap: () {
          if (locked) {
            Navigator.of(context).push(fade(const PremiumScreen()));
            return;
          }
          Navigator.of(context).push(fade(LessonScreen(lang: lang, stage: _stage, unit: u))).then((_) => setState(() {}));
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDone ? (p.dark ? Zc.surface2 : Zc.mintWash) : p.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isDone ? Zc.leaf.withValues(alpha: .5) : p.line),
          ),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(shape: BoxShape.circle, color: isDone ? Zc.leaf : (locked ? p.card2 : (p.dark ? Colors.white : Zc.green))),
              child: Icon(isDone ? Icons.check_rounded : (locked ? Icons.lock_rounded : Icons.play_arrow_rounded), color: isDone ? Colors.white : (locked ? p.sub : (p.dark ? Colors.black : Colors.white))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Unit ${u + 1}', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600)),
                Text(stageTopics[_stage][u], style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 16)),
              ]),
            ),
            if (isDone) const Text('+10 ⭐', style: TextStyle(color: Zc.leaf, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }
}

/// One unit: phrases with native audio, a tip, a short dialogue and a quick quiz.
class LessonScreen extends StatefulWidget {
  final String lang;
  final int stage, unit;
  const LessonScreen({super.key, required this.lang, required this.stage, required this.unit});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  Map? _l;
  Object? _err;
  final _player = AudioPlayer();
  int? _playing;
  // quiz
  bool _quiz = false;
  int _qi = 0, _score = 0;
  List<int> _order = [];
  List<int> _opts = [];
  int? _picked;

  @override
  void initState() {
    super.initState();
    _load();
    _player.onPlayerComplete.listen((_) => mounted ? setState(() => _playing = null) : null);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final r = await api.post('/ai/lesson', {'lang': widget.lang, 'stage': widget.stage, 'unit': widget.unit}, const Duration(seconds: 60));
      setState(() => _l = r);
    } catch (e) {
      setState(() => _err = e);
    }
  }

  Future<void> _say(int i, String text) async {
    setState(() => _playing = i);
    try {
      final r = await api.post('/ai/speak', {'lang': widget.lang, 'text': text});
      await _player.play(BytesSource(base64Decode(r['audio']), mimeType: r['type']));
    } catch (e) {
      if (mounted) {
        setState(() => _playing = null);
        toast(context, e);
      }
    }
  }

  void _startQuiz() {
    final n = (_l!['phrases'] as List).length;
    _order = (List.generate(n, (i) => i)..shuffle()).take(min(5, n)).toList();
    setState(() {
      _quiz = true;
      _qi = 0;
      _score = 0;
    });
    _makeOpts();
  }

  void _makeOpts() {
    final n = (_l!['phrases'] as List).length;
    final right = _order[_qi];
    final others = (List.generate(n, (i) => i)..remove(right)..shuffle()).take(2).toList();
    setState(() {
      _opts = [right, ...others]..shuffle();
      _picked = null;
    });
  }

  Future<void> _answer(int i) async {
    if (_picked != null) return;
    setState(() => _picked = i);
    if (i == _order[_qi]) _score++;
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (_qi < _order.length - 1) {
      setState(() => _qi++);
      _makeOpts();
    } else {
      setState(() => _qi++);
      if (_score >= (_order.length * .6)) {
        final done = ((store.prefs['done'] as List?) ?? []).cast<String>().toSet()..add('${widget.lang}:${widget.stage}:${widget.unit}');
        await store.set('done', done.toList());
        try {
          await api.post('/zl/points/earn', {'reason': 'lesson'});
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: Text(stageTopics[widget.stage][widget.unit], style: display(24, color: p.text))),
      body: _err != null
          ? ErrorView(_err!, _load)
          : _l == null
              ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [NuruBot(size: 150, emotion: 'thinking'), SizedBox(height: 8), Text('Nuru is preparing your lesson…')]))
              : _quiz
                  ? _quizView(context)
                  : _lessonView(context),
    );
  }

  Widget _lessonView(BuildContext context) {
    final p = context.p;
    final phrases = (_l!['phrases'] as List);
    final talk = (_l!['talk'] as List?) ?? [];
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
      Text(_l!['about'] ?? '', style: TextStyle(color: p.sub, fontSize: 15)),
      if ((_l!['tip'] ?? '').toString().isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.dark ? Zc.surface : Zc.mintWash, borderRadius: BorderRadius.circular(20)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('💡', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(child: Text(_l!['tip'], style: TextStyle(color: p.text, height: 1.5))),
          ]),
        ),
      const SizedBox(height: 18),
      for (var i = 0; i < phrases.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Press(
            onTap: () => _say(i, phrases[i][0]),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _playing == i ? Zc.leaf : p.line, width: _playing == i ? 1.6 : 1)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(phrases[i][0], style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 17)),
                    const SizedBox(height: 2),
                    Text(phrases[i][1], style: TextStyle(color: p.sub)),
                    if ((phrases[i] as List).length > 2 && (phrases[i][2] ?? '').toString().isNotEmpty) Text('/${phrases[i][2]}/', style: TextStyle(color: p.sub, fontStyle: FontStyle.italic, fontSize: 12.5)),
                  ]),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: _playing == i ? Zc.leaf : p.card2),
                  child: Icon(_playing == i ? Icons.graphic_eq_rounded : Icons.volume_up_rounded, color: _playing == i ? Colors.white : p.text, size: 20),
                ),
              ]),
            ),
          ),
        ),
      if (talk.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text('A little conversation', style: display(22, color: p.text)),
        const SizedBox(height: 10),
        for (final t in talk)
          Align(
            alignment: t[0] == 'A' ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              constraints: const BoxConstraints(maxWidth: 280),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: t[0] == 'A' ? p.card : (p.dark ? Colors.white : Zc.green), borderRadius: BorderRadius.circular(18)),
              child: Text(phrases[t[1]][0], style: TextStyle(color: t[0] == 'A' ? p.text : (p.dark ? Colors.black : Colors.white), fontWeight: FontWeight.w600)),
            ),
          ),
      ],
      const SizedBox(height: 20),
      Pill('Quick quiz (+10 points)', icon: Icons.bolt_rounded, onTap: _startQuiz),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () async {
          final phrase = await showDialog<String>(context: context, builder: (_) => _ReportDialog(phrases: phrases.map((e) => e[0] as String).toList()));
          if (phrase == null) return;
          try {
            await api.post('/ai/report', {'lang': widget.lang, 'phrase': phrase, 'note': 'Reported from ZuaLingo'});
            if (context.mounted) toast(context, 'Thank you! A native speaker will check it.');
          } catch (e) {
            if (context.mounted) toast(context, e);
          }
        },
        child: Text('Something sounds wrong? Tell a native speaker', style: TextStyle(color: p.sub)),
      ),
    ]);
  }

  Widget _quizView(BuildContext context) {
    final p = context.p;
    final phrases = (_l!['phrases'] as List);
    if (_qi >= _order.length) {
      final pass = _score >= _order.length * .6;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            NuruBot(size: 200, emotion: pass ? 'excited' : 'empathetic'),
            const SizedBox(height: 10),
            Text(pass ? 'Amazing! $_score/${_order.length}' : 'So close! $_score/${_order.length}', style: display(32, color: p.text)),
            const SizedBox(height: 6),
            Text(pass ? 'Unit complete. +10 points 🎉' : "Let's look at the phrases once more and try again.", textAlign: TextAlign.center, style: TextStyle(color: p.sub)),
            const SizedBox(height: 22),
            Pill(pass ? 'Back to lessons' : 'Try again', onTap: pass ? () => Navigator.pop(context) : () => setState(() => _quiz = false)),
          ]),
        ),
      );
    }
    final q = phrases[_order[_qi]];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LinearProgressIndicator(value: _qi / _order.length, minHeight: 6, borderRadius: BorderRadius.circular(6), color: Zc.leaf, backgroundColor: p.card2),
        const SizedBox(height: 30),
        Text('What does this mean?', style: TextStyle(color: p.sub)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(q[0], style: display(32, color: p.text))),
          RoundBtn(Icons.volume_up_rounded, onTap: () => _say(-1, q[0])),
        ]),
        const SizedBox(height: 26),
        for (final o in _opts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Press(
              onTap: () => _answer(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _picked == null ? p.card : (o == _order[_qi] ? Zc.leaf.withValues(alpha: .2) : (o == _picked ? Zc.danger.withValues(alpha: .15) : p.card)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _picked == null ? p.line : (o == _order[_qi] ? Zc.leaf : (o == _picked ? Zc.danger : p.line)), width: 1.5),
                ),
                child: Text(phrases[o][1], style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 16)),
              ),
            ),
          ),
        const Spacer(),
        Center(child: Text('Learning ${widget.lang} with ZuaLingo', style: TextStyle(color: p.sub, fontSize: 12))),
        TextButton(onPressed: () => Shell.of(context)?.go(3), child: const SizedBox()),
      ]),
    );
  }
}

class _ReportDialog extends StatelessWidget {
  final List<String> phrases;
  const _ReportDialog({required this.phrases});
  @override
  Widget build(BuildContext context) => SimpleDialog(
        title: const Text('Which phrase looks wrong?'),
        children: [for (final p in phrases) SimpleDialogOption(onPressed: () => Navigator.pop(context, p), child: Text(p))],
      );
}
