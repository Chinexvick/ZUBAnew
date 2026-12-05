import 'dart:math' as m;
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'shell.dart';

/// Games tab: honest "coming soon", three teasers, and a way to be told first.
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  bool _on = false, _busy = false;

  static const _games = [
    ('Word Duel', 'Face a friend. Same word, same clock. Who knows it first?', ZI.swap, Zc.leaf),
    ('Village Quest', 'Walk through a village and speak your way past every gate.', ZI.route, Zc.gold),
    ('Story Run', 'Race through a folktale, catching the words that matter.', ZI.bolt, Zc.lime),
  ];

  @override
  void initState() {
    super.initState();
    _on = store.prefs['gamesNotify'] == true;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _notify() async {
    setState(() => _busy = true);
    try {
      await api.post('/zl/waitlist', {'feature': 'games'});
    } catch (_) {}
    await store.set('gamesNotify', true);
    if (mounted) setState(() {
      _on = true;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return ListView(padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, navSpace + 20), children: [
      Text('Games', style: display(34, color: p.text)),
      const SizedBox(height: 6),
      Text('Learn by playing. Coming soon.', style: TextStyle(color: p.sub, fontSize: 16)),
      const SizedBox(height: 22),
      AspectRatio(
        aspectRatio: 1.25,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(fit: StackFit.expand, children: [
            Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p.dark ? const [Color(0xFF0E2A14), Color(0xFF0A1A0E)] : const [Color(0xFF0D5318), Color(0xFF166B25)]))),
            AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(painter: _Field(_c.value))),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(30)), child: const Text('COMING SOON', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4))),
                const SizedBox(height: 14),
                Text('Play your way\nto fluent.', style: display(30, color: Colors.white)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 26),
      Text('What we are building', style: display(20, color: p.text)),
      const SizedBox(height: 12),
      for (final g in _games)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: p.line)),
          child: Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: g.$4.withValues(alpha: .16), borderRadius: BorderRadius.circular(16)), child: Icon(g.$3, color: p.dark ? g.$4 : Zc.green, size: 26)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.$1, style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 3),
              Text(g.$2, style: TextStyle(color: p.sub, height: 1.35, fontSize: 13.5)),
            ])),
          ]),
        ),
      const SizedBox(height: 10),
      Pill(_on ? "You're on the list" : 'Tell me when it opens', icon: _on ? ZI.check_circle : ZI.bell, busy: _busy, onTap: _on ? null : _notify),
    ]);
  }
}

class _Field extends CustomPainter {
  final double t;
  _Field(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint();
    for (var i = 0; i < 46; i++) {
      final a = (i * 2.399963) + t * 6.2832 * (i.isEven ? 1 : -1) * .15;
      final r = (.12 + (i % 9) * .075) * s.width;
      final x = s.width * .72 + r * 0.9 * (i % 2 == 0 ? 1 : .8) * m.cos(a);
      final y = s.height * .32 + r * .7 * m.sin(a);
      paint.color = [Zc.lime, Zc.leaf, Zc.mint, Zc.gold][i % 4].withValues(alpha: .18 + (i % 5) * .08);
      canvas.drawCircle(Offset(x, y), 2 + (i % 4) * 1.6, paint);
    }
  }

  @override
  bool shouldRepaint(_Field o) => o.t != t;
}
