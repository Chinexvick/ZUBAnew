import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/langs.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'auth.dart';

String _photo(String id) => 'https://afrit-media.vercel.app/p/$id.webp';

/// "Let's get to know you": a deck of cards with chips and Previous / Next, like the AI chat in the video.
class Questions extends StatefulWidget {
  const Questions({super.key});
  @override
  State<Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<Questions> {
  int _q = 0;
  final _picked = <String>{};
  String _lang = store.prefs['language'] ?? 'Yoruba';
  int _level = 0;
  bool _busy = false;
  final _notify = {'Learning & Streaks': true, 'Places & Events': true, 'Friends & Communities': true};

  static const _bgs = ['Q43278', 'Q642979', 'Q213360', 'Q788084', 'Q11812902'];

  bool get _canNext => switch (_q) { 0 => _picked.isNotEmpty, _ => true };

  Future<void> _next() async {
    if (_q == 0) await store.set('interests', _picked.toList());
    if (_q == 1) await store.set('language', _lang);
    if (_q == 2) await store.set('level', _level);
    if (_q < 4) {
      setState(() => _q++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await store.set('onboarded', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fade(const AuthScreen(login: false)));
  }

  Future<void> _location() async {
    setState(() => _busy = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      await store.set('location', perm == LocationPermission.always || perm == LocationPermission.whileInUse);
    } catch (_) {}
    if (mounted) setState(() => _busy = false);
    _next();
  }

  Future<void> _notifications(bool on) async {
    if (on) {
      setState(() => _busy = true);
      final s = await Permission.notification.request();
      await store.set('notify', s.isGranted);
      await store.set('notifyTopics', _notify.entries.where((e) => e.value).map((e) => e.key).toList());
      if (mounted) setState(() => _busy = false);
    } else {
      await store.set('notify', false);
    }
    _finish();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildTheme(true), // this flow always uses the video's dark look
      child: Builder(builder: (context) {
        return Scaffold(
          backgroundColor: Zc.night,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  RoundBtn(Icons.arrow_back_ios_new_rounded, size: 40, onTap: _q == 0 ? () => Navigator.maybePop(context) : () => setState(() => _q--)),
                  Expanded(child: Center(child: Text('Getting to know you', style: display(20, italic: true, color: Colors.white)))),
                  SizedBox(width: 40, child: Text('${_q + 1}/5', textAlign: TextAlign.right, style: const TextStyle(color: Zc.nightMuted, fontWeight: FontWeight.w600))),
                ]),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: (_q + 1) / 5),
                    duration: const Duration(milliseconds: 400),
                    builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 4, backgroundColor: Zc.surface, color: Zc.lime),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                  child: Stack(clipBehavior: Clip.none, children: [
                    // the deck behind the card
                    for (var d = 2; d >= 1; d--)
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(0, -d * 12.0),
                          child: Transform.scale(scale: 1 - d * .05, child: Container(decoration: BoxDecoration(color: d == 1 ? Zc.surface2 : Zc.surface, borderRadius: BorderRadius.circular(32)))),
                        ),
                      ),
                    Positioned.fill(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 420),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(a), child: c)),
                        child: _card(_q),
                      ),
                    ),
                  ]),
                ),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: _buttons()),
            ]),
          ),
        );
      }),
    );
  }

  Widget _buttons() {
    if (_q == 3) {
      return Row(children: [
        Expanded(child: _grey('Maybe later', _next)),
        const SizedBox(width: 10),
        Expanded(child: _white('Allow location', _location)),
      ]);
    }
    if (_q == 4) {
      return Row(children: [
        Expanded(child: _grey('Keep off for now', () => _notifications(false))),
        const SizedBox(width: 10),
        Expanded(child: _white('Turn on', () => _notifications(true))),
      ]);
    }
    return Row(children: [
      Expanded(child: _grey('Previous', _q == 0 ? null : () => setState(() => _q--))),
      const SizedBox(width: 10),
      Expanded(child: _white('Next', _canNext ? _next : null)),
    ]);
  }

  Widget _grey(String t, VoidCallback? onTap) => Press(
        onTap: onTap,
        child: Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Zc.surface, borderRadius: BorderRadius.circular(26)),
          child: Text(t, style: TextStyle(color: onTap == null ? Zc.nightMuted.withValues(alpha: .5) : Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
        ),
      );
  Widget _white(String t, VoidCallback? onTap) => Press(
        onTap: _busy ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: onTap == null ? Zc.surface2 : Colors.white, borderRadius: BorderRadius.circular(26)),
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black))
              : Text(t, style: TextStyle(color: onTap == null ? Zc.nightMuted : Colors.black, fontWeight: FontWeight.w700, fontSize: 15)),
        ),
      );

  Widget _shell({required int key, required String a, required String b, String? sub, required Widget child}) {
    return ClipRRect(
      key: ValueKey(key),
      borderRadius: BorderRadius.circular(32),
      child: Stack(fit: StackFit.expand, children: [
        NetImg(_photo(_bgs[key])),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
              Colors.black.withValues(alpha: .55),
              Colors.black.withValues(alpha: .15),
              Colors.black.withValues(alpha: .78),
            ], stops: const [0, .35, 1]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Headline(a, b, size: 32, color: Colors.white, align: TextAlign.center),
            if (sub != null) ...[const SizedBox(height: 8), Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, height: 1.4))],
            const SizedBox(height: 14),
            Expanded(child: child),
          ]),
        ),
      ]),
    );
  }

  Widget _card(int q) {
    switch (q) {
      case 0:
        return _shell(
          key: 0,
          a: 'What brings you',
          b: 'to ZuaLingo?',
          sub: 'Pick as many as you like.',
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 10, children: [
              for (final it in interests)
                Chip2('${it[1]}  ${it[0]}', onImage: true, on: _picked.contains(it[0]), onTap: () => setState(() => _picked.contains(it[0]) ? _picked.remove(it[0]) : _picked.add(it[0]))),
            ]),
          ),
        );
      case 1:
        return _shell(
          key: 1,
          a: 'Which language',
          b: 'do you want to learn?',
          child: Glass(
            padding: const EdgeInsets.symmetric(vertical: 6),
            tint: Colors.black.withValues(alpha: .3),
            child: ListView(padding: EdgeInsets.zero, children: [
              for (final e in languages.entries)
                Press(
                  onTap: () => setState(() => _lang = e.key),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: _lang == e.key ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.key, style: TextStyle(color: _lang == e.key ? Colors.black : Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                          Text(e.value, style: TextStyle(color: _lang == e.key ? Colors.black54 : Colors.white60, fontSize: 12.5)),
                        ]),
                      ),
                      if (_lang == e.key) const Icon(Icons.check_circle_rounded, color: Zc.green),
                    ]),
                  ),
                ),
            ]),
          ),
        );
      case 2:
        return _shell(
          key: 2,
          a: 'How much $_lang',
          b: 'do you know?',
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            for (var i = 0; i < levels.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Press(
                  onTap: () => setState(() => _level = i),
                  child: Glass(
                    radius: 20,
                    tint: _level == i ? Colors.white : Colors.black.withValues(alpha: .28),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(children: [
                      _bars(i + 1, _level == i),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(levels[i], style: TextStyle(color: _level == i ? Colors.black : Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                          Text(levelHints[i], style: TextStyle(color: _level == i ? Colors.black54 : Colors.white60, fontSize: 12.5)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        );
      case 3:
        return _shell(
          key: 3,
          a: 'Spot local gems',
          b: 'and moments around you',
          sub: "We'll show places, food spots and events near you. Your exact location is never shared on your profile.",
          child: const Align(alignment: Alignment.bottomCenter, child: Icon(Icons.near_me_rounded, size: 64, color: Colors.white)),
        );
      default:
        return _shell(
          key: 4,
          a: 'Keep yourself updated.',
          b: 'Your way.',
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            for (final k in _notify.keys)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Glass(
                  radius: 20,
                  tint: Colors.black.withValues(alpha: .3),
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                  child: Row(children: [
                    Icon(k.startsWith('Learning') ? Icons.local_fire_department_rounded : k.startsWith('Places') ? Icons.place_rounded : Icons.people_alt_rounded, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text(k, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                    Switch(value: _notify[k]!, activeTrackColor: Zc.leaf, onChanged: (v) => setState(() => _notify[k] = v)),
                  ]),
                ),
              ),
          ]),
        );
    }
  }

  Widget _bars(int n, bool on) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 1; i <= 4; i++)
            Container(
              margin: const EdgeInsets.only(right: 2),
              width: 5,
              height: 6.0 + i * 4,
              decoration: BoxDecoration(color: i <= n ? (on ? Zc.green : Zc.lime) : (on ? Colors.black12 : Colors.white24), borderRadius: BorderRadius.circular(3)),
            ),
        ],
      );
}
