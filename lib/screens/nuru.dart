import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../ui/zi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import '../core/api.dart';
import '../core/langs.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/dot_orb.dart';
import '../ui/nuru_bot.dart';
import 'settings.dart';
import 'shell.dart';
import 'travel.dart';

class Msg {
  final String role; // user | nuru | card
  final String text;
  final Map? data; // travel cards
  Msg(this.role, this.text, {this.data});
}

/// Nuru: voice first, with a glowing glass orb; switch to chat any time.
class NuruScreen extends StatefulWidget {
  final bool standalone;
  final String? travel; // 'flight' | 'hotel'
  final String? place;
  final String? opening;
  final String? language;
  const NuruScreen({super.key, this.standalone = false, this.travel, this.place, this.opening, this.language});
  @override
  State<NuruScreen> createState() => _NuruScreenState();
}

enum _Phase { idle, listening, thinking, speaking }

class _NuruScreenState extends State<NuruScreen> with TickerProviderStateMixin {
  final _msgs = <Msg>[];
  late bool _voice = widget.opening == null || widget.travel == null;
  _Phase _phase = _Phase.idle;
  String _emotion = 'happy';
  List<String> _suggest = [];
  Map? _trip;
  bool _travel = false;
  late String _lang = widget.language ?? store.prefs['nuruLang'] ?? 'English';

  final _rec = AudioRecorder();
  final _player = AudioPlayer();
  final _level = ValueNotifier<double>(0);
  StreamSubscription? _ampSub;
  Timer? _silence, _maxTimer;
  bool _heardVoice = false;
  String? _recPath;
  final _input = TextEditingController();
  final _sc = ScrollController();
  late final _ring = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  final _queue = <Map>[]; // clips waiting to play, in order
  Future<Map>? _restClip; // the rest of the reply, fetched while the first sentence plays
  bool _hands = true; // keep listening after Nuru finishes talking
  int _turn = 0; // lets an interrupted reply stop queuing audio
  Timer? _pulse;

  @override
  void initState() {
    super.initState();
    _travel = widget.travel != null;
    if (_travel) _trip = {'kind': widget.travel};
    _player.onPlayerComplete.listen((_) => _playNext());
    if (widget.opening != null) {
      _voice = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(widget.opening!));
    } else {
      _suggest = ['Where should I travel in Africa?', 'Teach me a ${store.language} greeting', 'Help me book a flight'];
    }
  }

  @override
  void dispose() {
    _turn++;
    _pulse?.cancel();
    _ampSub?.cancel();
    _silence?.cancel();
    _maxTimer?.cancel();
    _rec.dispose();
    _player.dispose();
    _ring.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- talking
  Future<void> _send(String text, {String? audio}) async {
    if (text.trim().isEmpty && audio == null) return;
    _turn++;
    _queue.clear();
    _restClip = null;
    await _player.stop();
    final history = _msgs.where((m) => m.role != 'card').map((m) => {'role': m.role, 'text': m.text}).toList();
    setState(() {
      if (text.isNotEmpty) _msgs.add(Msg('user', text));
      _phase = _Phase.thinking;
      _emotion = 'thinking';
      _suggest = [];
    });
    _scroll();
    try {
      final r = await api.post('/zl/nuru', {
        if (text.isNotEmpty) 'text': text,
        if (audio != null) 'audio': audio,
        'history': history.length > 14 ? history.sublist(history.length - 14) : history,
        'voice': store.prefs['voice'] ?? 'amara',
        'language': _lang,
        'speak': _voice,
        if (_travel) 'trip': _trip ?? {},
        if (_travel) 'travel': true,
        if (widget.place != null) 'place': widget.place,
      }, const Duration(seconds: 70));
      if (!mounted) return;
      setState(() {
        if (audio != null && (r['heard'] ?? '').toString().isNotEmpty) _msgs.add(Msg('user', r['heard']));
        _msgs.add(Msg('nuru', r['reply']));
        _emotion = r['emotion'] ?? 'happy';
        _suggest = ((r['suggestions'] as List?) ?? []).cast<String>();
        if (r['trip'] != null) _trip = {...?_trip, ...Map<String, dynamic>.from(r['trip'])};
        if (r['wantsTravel'] == true && !_travel) {
          _travel = true;
          _trip ??= {};
        }
        _phase = _Phase.idle;
      });
      _scroll();
      if (r['audio'] != null && _voice) {
        final turn = ++_turn;
        _queue
          ..clear()
          ..add({'audio': r['audio'], 'type': r['audioType']});
        final rest = (r['rest'] ?? '').toString();
        _restClip = rest.isEmpty ? null : _fetchSay(rest);
        _playNext(turn: turn);
      } else if (_voice) {
        _afterSpeaking();
      }
      if (r['ready'] == true && _trip != null) _search();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.idle;
        _emotion = 'empathetic';
        _msgs.add(Msg('nuru', e is ApiError ? e.message : 'Oops, I lost my connection for a second. Can you say that again?'));
      });
    }
  }

  Future<Map> _fetchSay(String text) async {
    final r = await api.post('/zl/nuru/say', {'text': text, 'voice': store.prefs['voice'] ?? 'amara', 'language': _lang}, const Duration(seconds: 40));
    return {'audio': r['audio'], 'type': r['type']};
  }

  Future<void> _playNext({int? turn}) async {
    if (!mounted || (turn != null && turn != _turn)) return;
    if (_queue.isEmpty && _restClip != null) {
      final f = _restClip!;
      _restClip = null;
      try {
        _queue.add(await f);
      } catch (_) {}
    }
    if (_queue.isEmpty) return _afterSpeaking();
    final c = _queue.removeAt(0);
    setState(() => _phase = _Phase.speaking);
    _startPulse();
    try {
      await _player.play(BytesSource(base64Decode(c['audio']), mimeType: c['type']));
    } catch (_) {
      _afterSpeaking();
    }
  }

  void _startPulse() {
    _pulse?.cancel();
    final r = Random();
    _pulse = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (_phase != _Phase.speaking) return _pulse?.cancel();
      _level.value = (.25 + r.nextDouble() * .6);
    });
  }

  /// Nuru has finished: back to listening, like a real conversation.
  void _afterSpeaking() {
    _pulse?.cancel();
    _level.value = 0;
    if (!mounted) return;
    setState(() => _phase = _Phase.idle);
    if (_hands && _voice && _msgs.isNotEmpty) Future.delayed(const Duration(milliseconds: 350), () => mounted && _phase == _Phase.idle && _voice && _hands ? _toggleMic() : null);
  }

  Future<void> _search() async {
    final kind = _trip!['kind'] == 'hotel' ? 'hotel' : 'flight';
    setState(() {
      _phase = _Phase.thinking;
      _emotion = 'curious';
    });
    try {
      final r = await api.post('/zl/travel/${kind}s', {'trip': _trip});
      setState(() {
        _phase = _Phase.idle;
        if (r['ready'] == false) {
          _emotion = 'calm';
          _msgs.add(Msg('card', '', data: {'type': 'soon', 'trip': r['trip']}));
        } else {
          _emotion = 'excited';
          _msgs.add(Msg('card', '', data: {'type': 'offers', 'kind': kind, 'set': r['set'], 'trip': r['trip'], 'offers': r['offers']}));
        }
      });
      _scroll();
    } catch (e) {
      setState(() {
        _phase = _Phase.idle;
        _emotion = 'empathetic';
        _msgs.add(Msg('nuru', e is ApiError ? "Hmm, ${e.message.toLowerCase()}. Shall we fix that?" : 'I could not search just now. Try again in a moment?'));
      });
    }
  }

  void _scroll() => Future.delayed(const Duration(milliseconds: 120), () {
        if (_sc.hasClients) _sc.animateTo(_sc.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      });

  // ---------------------------------------------------------------- listening
  Future<void> _toggleMic() async {
    if (_phase == _Phase.listening) return _stopListening(send: true);
    if (_phase == _Phase.speaking) {
      _turn++;
      _queue.clear();
      _restClip = null;
      _pulse?.cancel();
      await _player.stop();
      setState(() => _phase = _Phase.idle);
      return;
    }
    if (_phase == _Phase.thinking) return;
    final ok = await Permission.microphone.request();
    if (!ok.isGranted) {
      if (mounted) toast(context, 'Nuru needs the microphone to hear you. You can also type.');
      return;
    }
    final dir = await getTemporaryDirectory();
    _recPath = '${dir.path}/nuru_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1, bitRate: 48000), path: _recPath!);
    _heardVoice = false;
    setState(() {
      _phase = _Phase.listening;
      _emotion = 'happy';
    });
    store.tap();
    _ampSub = _rec.onAmplitudeChanged(const Duration(milliseconds: 90)).listen((a) {
      final v = ((a.current + 52) / 46).clamp(0.0, 1.0);
      _level.value = v;
      if (v > .32) {
        _heardVoice = true;
        _silence?.cancel();
        _silence = null;
      } else if (_heardVoice && _silence == null) {
        _silence = Timer(const Duration(milliseconds: 1500), () => _stopListening(send: true));
      }
    });
    _maxTimer = Timer(const Duration(seconds: 30), () => _stopListening(send: true));
  }

  Future<void> _stopListening({required bool send}) async {
    _ampSub?.cancel();
    _silence?.cancel();
    _silence = null;
    _maxTimer?.cancel();
    _level.value = 0;
    final path = await _rec.stop();
    if (!mounted) return;
    setState(() => _phase = _Phase.idle);
    if (!send || path == null) return;
    final f = File(path);
    if (!_heardVoice || !await f.exists() || await f.length() < 2000) {
      setState(() => _emotion = 'curious');
      return;
    }
    final b64 = base64Encode(await f.readAsBytes());
    unawaited(f.delete());
    _send('', audio: b64);
  }

  // ---------------------------------------------------------------- UI
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: buildTheme(true),
      child: Builder(builder: (context) {
        return Scaffold(
          backgroundColor: const Color(0xFF0B0F0B),
          resizeToAvoidBottomInset: true,
          body: Stack(children: [
            // soft green light behind Nuru
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _ring,
                builder: (_, __) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, _voice ? -.2 : -1.2),
                      radius: 1.1,
                      colors: [Color.lerp(const Color(0xFF1B3A1B), const Color(0xFF244A1E), (sin(_ring.value * 2 * pi) + 1) / 2)!, const Color(0xFF0B0F0B)],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(children: [
                _header(context),
                Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 450), child: _voice ? _voiceView(context) : _chatView(context))),
              ]),
            ),
          ]),
        );
      }),
    );
  }

  Widget _header(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
        child: Row(children: [
          if (widget.standalone) RoundBtn(ZI.chev_left, size: 40, onTap: () => Navigator.pop(context)) else const SizedBox(width: 40),
          Expanded(
            child: Press(
              onTap: _pickLanguage,
              child: Column(children: [
                Text(_travel ? 'Nuru · Travel' : 'Nuru', style: display(20, color: Colors.white)),
                Row(mainAxisSize: MainAxisSize.min, children: [Text(_lang, style: const TextStyle(color: Colors.white54, fontSize: 12.5)), const SizedBox(width: 3), const Icon(ZI.chev_down, size: 14, color: Colors.white54)]),
              ]),
            ),
          ),
          RoundBtn(ZI.volume, size: 40, onTap: () => Navigator.of(context).push(fade(const VoiceSettings()))),
          const SizedBox(width: 8),
          RoundBtn(_voice ? ZI.comment : ZI.graphic_eq, size: 40, onTap: () async {
            if (_phase == _Phase.listening) await _stopListening(send: false);
            setState(() => _voice = !_voice);
            _scroll();
          }),
        ]),
      );

  Future<void> _pickLanguage() async {
    final l = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: ListView(children: [
          for (final l in ['English', ...languages.keys])
            ListTile(title: Text(l), subtitle: l == 'English' ? null : Text(languages[l]!), trailing: l == _lang ? const Icon(ZI.check, color: Zc.lime) : null, onTap: () => Navigator.pop(context, l)),
        ]),
      ),
    );
    if (l != null) {
      setState(() => _lang = l);
      store.set('nuruLang', l);
    }
  }


  OrbMode get _mode => switch (_phase) { _Phase.listening => OrbMode.listening, _Phase.thinking => OrbMode.thinking, _Phase.speaking => OrbMode.speaking, _ => OrbMode.idle };

  Widget _voiceView(BuildContext context) {
    final lastNuru = _msgs.lastWhere((m) => m.role == 'nuru', orElse: () => Msg('nuru', ''));
    final lastUser = _msgs.lastWhere((m) => m.role == 'user', orElse: () => Msg('user', ''));
    final lastCard = _msgs.isNotEmpty && _msgs.last.role == 'card' ? _msgs.last : null;
    final fresh = _msgs.isEmpty && _phase == _Phase.idle;
    final h = MediaQuery.sizeOf(context).height;
    final orb = min(270.0, h * .29);
    final label = switch (_phase) { _Phase.listening => 'Listening', _Phase.thinking => 'Thinking', _Phase.speaking => 'Speaking', _ => fresh ? 'Tap the dots to talk' : 'Tap to talk' };
    String caption;
    if (_phase == _Phase.listening) {
      caption = '';
    } else if (_phase == _Phase.thinking) {
      caption = lastUser.text;
    } else {
      caption = lastNuru.text;
    }
    return Column(key: const ValueKey('voice'), children: [
      const SizedBox(height: 8),
      Press(
        onTap: _toggleMic,
        scale: .98,
        child: SizedBox(
          height: orb + 20,
          child: Center(child: ValueListenableBuilder<double>(valueListenable: _level, builder: (_, v, __) => DotOrb(size: orb, level: v, mode: _mode))),
        ),
      ),
      Text(label.toUpperCase(), style: TextStyle(color: _phase == _Phase.idle ? Colors.white38 : Zc.lime, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.8)),
      const SizedBox(height: 14),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Column(key: ValueKey('$_phase${_msgs.length}'), children: [
              if (fresh) ...[
                Text('Hi ${store.firstName}', textAlign: TextAlign.center, style: display(30, color: Colors.white)),
                const SizedBox(height: 6),
                const Text('Ask me anything about Africa, out loud.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 16)),
                const SizedBox(height: 24),
                _ideas(context),
              ] else if (caption.isNotEmpty)
                Text(caption, textAlign: TextAlign.center, style: _phase == _Phase.thinking ? const TextStyle(color: Colors.white54, fontSize: 18, height: 1.4) : (caption.length > 90 ? const TextStyle(color: Colors.white, fontSize: 19, height: 1.45, fontWeight: FontWeight.w500) : display(25, color: Colors.white))),
              if (lastCard != null && _phase == _Phase.idle) ...[
                const SizedBox(height: 16),
                Press(onTap: () => setState(() => _voice = false), child: const Glass(radius: 20, child: Row(children: [Icon(ZI.flight, color: Zc.lime), SizedBox(width: 10), Expanded(child: Text('Your options are ready. Tap to see them.', style: TextStyle(color: Colors.white)))]))),
              ],
            ]),
          ),
        ),
      ),
      if (_suggest.isNotEmpty && _phase == _Phase.idle && _msgs.isNotEmpty)
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            for (final s in _suggest) Padding(padding: const EdgeInsets.only(right: 8), child: Chip2(s, onImage: true, onTap: () => _send(s))),
          ]),
        ),
      const SizedBox(height: 10),
      _controls(context),
      const SizedBox(height: navSpace - 20),
    ]);
  }

  /// Three plain controls: type instead, the big talk button, and hands-free.
  Widget _controls(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _ctl(ZI.keyboard, 'Type', () => setState(() => _voice = false)),
          Press(
            onTap: _toggleMic,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _phase == _Phase.listening || _phase == _Phase.speaking ? Colors.white : Zc.lime, boxShadow: [BoxShadow(color: Zc.lime.withValues(alpha: .35), blurRadius: 28)]),
              child: Icon(_phase == _Phase.listening || _phase == _Phase.speaking ? ZI.stop : ZI.mic, color: Colors.black, size: 30),
            ),
          ),
          _ctl(ZI.graphic_eq, 'Hands-free', () => setState(() => _hands = !_hands), on: _hands),
        ]),
      );

  Widget _ctl(IconData i, String t, VoidCallback f, {bool on = false}) => Press(
        onTap: f,
        child: SizedBox(
          width: 84,
          child: Column(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: on ? Zc.lime.withValues(alpha: .18) : Colors.white.withValues(alpha: .08), border: Border.all(color: on ? Zc.lime.withValues(alpha: .6) : Colors.white12)), child: Icon(i, color: on ? Zc.lime : Colors.white70, size: 22)),
            const SizedBox(height: 6),
            Text(t, maxLines: 1, textAlign: TextAlign.center, style: TextStyle(color: on ? Zc.lime : Colors.white54, fontSize: 11.5, fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
          ]),
        ),
      );

  Widget _ideas(BuildContext context) {
    final items = <(IconData, String, String)>[
      (ZI.explore, 'Surprise me with a place', 'Surprise me with a beautiful place in Africa I have never heard of'),
      (ZI.flight, 'Help me book a flight', 'I want to book a flight'),
      (ZI.utensils, 'What should I cook?', 'What African dish should I try this week, and how do I make it?'),
      (ZI.translate, 'Practise ${store.language}', "Let's practise ${store.language}, start easy"),
    ];
    return Column(children: [
      for (final it in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Press(
            onTap: () {
              if (it.$3.contains('flight')) {
                _travel = true;
                _trip = {'kind': 'flight'};
              }
              _send(it.$3);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: Colors.white.withValues(alpha: .06), border: Border.all(color: Colors.white.withValues(alpha: .1))),
              child: Row(children: [Icon(it.$1, color: Zc.lime, size: 22), const SizedBox(width: 14), Expanded(child: Text(it.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15.5))), const Icon(ZI.chev_right, color: Colors.white38, size: 18)]),
            ),
          ),
        ),
    ]);
  }

  Widget _chatView(BuildContext context) {
    return Column(key: const ValueKey('chat'), children: [
      Expanded(
        child: ListView.builder(
          controller: _sc,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          itemCount: _msgs.length + (_phase == _Phase.thinking ? 1 : 0) + (_msgs.isEmpty ? 1 : 0),
          itemBuilder: (_, i) {
            if (_msgs.isEmpty && i == 0) {
              return Column(children: [
                const SizedBox(height: 20),
                const DotOrb(size: 170),
                const SizedBox(height: 10),
                Text('Hi ${store.firstName}, what shall we do today?', textAlign: TextAlign.center, style: display(24, color: Colors.white)),
              ]);
            }
            if (i >= _msgs.length) return const _Typing();
            final m = _msgs[i];
            if (m.role == 'card') return _card(context, m.data!);
            final me = m.role == 'user';
            return Align(
              alignment: me ? Alignment.centerRight : Alignment.centerLeft,
              child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (!me) const Padding(padding: EdgeInsets.only(right: 6, bottom: 4), child: MiniOrb(size: 26)),
                Flexible(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 300),
                    builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 10), child: child)),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                      decoration: BoxDecoration(
                        color: me ? Colors.white : Colors.white.withValues(alpha: .08),
                        borderRadius: BorderRadius.only(topLeft: const Radius.circular(20), topRight: const Radius.circular(20), bottomLeft: Radius.circular(me ? 20 : 4), bottomRight: Radius.circular(me ? 4 : 20)),
                        border: me ? null : Border.all(color: Colors.white12),
                      ),
                      child: SelectableText(m.text, style: TextStyle(color: me ? Colors.black : Colors.white, height: 1.45, fontSize: 15)),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
      if (_suggest.isNotEmpty && _phase == _Phase.idle)
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
            for (final s in _suggest) Padding(padding: const EdgeInsets.only(right: 8), child: Chip2(s, onImage: true, onTap: () => _send(s))),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Glass(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
          tint: Colors.white.withValues(alpha: .08),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.send,
                onSubmitted: (v) {
                  _input.clear();
                  _send(v);
                },
                decoration: InputDecoration(
                  hintText: _travel ? 'Tell Nuru about your trip' : 'Ask about places, food, phrases',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            Press(
              onTap: () {
                if (_input.text.trim().isEmpty) {
                  setState(() => _voice = true);
                  _toggleMic();
                } else {
                  final v = _input.text;
                  _input.clear();
                  _send(v);
                }
              },
              child: ListenableBuilder(
                listenable: _input,
                builder: (_, __) => Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Zc.lime),
                  child: Icon(_input.text.trim().isEmpty ? ZI.mic : ZI.arrow_up, color: Colors.black),
                ),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _card(BuildContext context, Map d) {
    if (d['type'] == 'soon') return TravelSoonCard(trip: d['trip']);
    return OffersCard(
      kind: d['kind'],
      set: d['set'],
      trip: d['trip'],
      offers: (d['offers'] as List).cast<Map>(),
      onBooked: (ref) {
        setState(() {
          _emotion = 'excited';
          _msgs.add(Msg('nuru', "You're booked. I've sent your ticket to your email and saved it in My Trips. I'll keep an eye on everything and tell you if anything changes. Safe travels, my friend."));
        });
        _scroll();
      },
    );
  }
}

class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(left: 32, top: 6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(20)),
          child: AnimatedBuilder(
            animation: _a,
            builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Zc.lime.withValues(alpha: .35 + .65 * ((sin((_a.value * 2 * pi) - i * .9) + 1) / 2))),
                ),
            ]),
          ),
        ),
      );
}
