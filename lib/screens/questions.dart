import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/langs.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'auth.dart';

/// "Getting to know you". One clear question per screen. What you pick changes what you are asked next:
/// learners get language and level, travellers get trip styles, people from Africa are asked if they are happy to answer travellers' questions.
class Questions extends StatefulWidget {
  const Questions({super.key});
  @override
  State<Questions> createState() => _QuestionsState();
}

class _Opt {
  final String id, label;
  final String? sub;
  final IconData icon;
  const _Opt(this.id, this.label, this.icon, [this.sub]);
}

const _goals = [
  _Opt('learn', 'Learn an African language', ZI.translate, 'Speak with real people, not just phrases'),
  _Opt('trip', 'Plan a trip to Africa', ZI.flight, 'Places, flights, hotels and local tips'),
  _Opt('roots', 'Reconnect with my roots', ZI.leaf, 'My people, my language, my food'),
  _Opt('people', 'Meet people from Africa', ZI.users, 'Ask locals and make friends'),
  _Opt('build', 'See what Africa is building', ZI.bolt, 'Startups, AI and creators'),
  _Opt('food', 'Discover food and culture', ZI.pot, 'Cook, taste and listen'),
];
const _origins = [
  _Opt('africa', 'I live in Africa', ZI.home),
  _Opt('diaspora', 'I am African, living abroad', ZI.globe),
  _Opt('visit', 'I plan to visit Africa', ZI.navigate),
  _Opt('curious', 'I am curious and learning', ZI.spark),
];
const _regions = [
  _Opt('west', 'West Africa', ZI.sun, 'Nigeria, Ghana, Senegal, Ivory Coast'),
  _Opt('east', 'East Africa', ZI.landscape, 'Kenya, Tanzania, Uganda, Rwanda'),
  _Opt('southern', 'Southern Africa', ZI.leaf, 'South Africa, Zimbabwe, Botswana, Zambia'),
  _Opt('horn', 'The Horn of Africa', ZI.flag, 'Ethiopia, Somalia, Eritrea'),
  _Opt('north', 'North Africa', ZI.moon, 'Morocco, Egypt, Tunisia, Algeria'),
  _Opt('central', 'Central Africa', ZI.droplet, 'DR Congo, Cameroon, Gabon'),
];
const _regionLangs = {
  'west': ['Yoruba', 'Igbo', 'Hausa', 'Twi', 'Wolof'],
  'east': ['Swahili', 'Luganda', 'Kinyarwanda'],
  'southern': ['Zulu', 'Xhosa', 'Shona', 'Sesotho', 'Setswana', 'Chichewa', 'Afrikaans'],
  'horn': ['Amharic', 'Somali', 'Oromo'],
  'north': ['Swahili', 'Hausa', 'Amharic'],
  'central': ['Lingala', 'Swahili', 'Kinyarwanda'],
};
const _topicSets = {
  'learn': [_Opt('t-greet', 'Greetings and daily talk', ZI.comment), _Opt('t-travel', 'Phrases for travel', ZI.flight), _Opt('t-work', 'Language for work', ZI.cap), _Opt('t-proverb', 'Proverbs and sayings', ZI.bookmark)],
  'trip': [_Opt('t-safari', 'Safari and wildlife', ZI.landscape), _Opt('t-beach', 'Beaches and islands', ZI.sun), _Opt('t-history', 'History and heritage', ZI.crown), _Opt('t-city', 'City life and nightlife', ZI.pin), _Opt('t-fest', 'Festivals and events', ZI.calendar)],
  'roots': [_Opt('t-tribe', 'The story of my people', ZI.users), _Opt('t-family', 'Words for my family', ZI.heart), _Opt('t-music', 'Music and dance', ZI.graphic_eq)],
  'people': [_Opt('t-ask', 'Asking locals', ZI.help), _Opt('t-comm', 'Communities and groups', ZI.users)],
  'build': [_Opt('t-startup', 'Startups and fintech', ZI.bolt), _Opt('t-ai', 'AI and technology', ZI.spark), _Opt('t-create', 'Creators and music', ZI.video)],
  'food': [_Opt('t-cook', 'Cooking African dishes', ZI.pot), _Opt('t-street', 'Street food', ZI.utensils), _Opt('t-fashion', 'Fashion and style', ZI.star)],
};

class _QuestionsState extends State<Questions> {
  final _goalSel = <String>{};
  String? _origin, _region;
  String _lang = store.prefs['language'] ?? 'Yoruba';
  int _level = 0;
  final _topicSel = <String>{};
  bool? _locals;
  final _country = TextEditingController();
  final _people = TextEditingController();
  int _i = 0;
  bool _busy = false;
  final _notify = {'Learning and streaks': true, 'Places and events': true, 'Friends and communities': true};

  bool get _wantsLanguage => _goalSel.contains('learn') || _goalSel.contains('roots');
  List<String> get _steps => [
        'goals',
        'origin',
        if (_origin != null && _origin != 'curious') 'region',
        if (_wantsLanguage) ...['language', 'level'],
        'topics',
        if (_origin == 'africa' || _origin == 'diaspora') 'locals',
        'location',
        'notify',
      ];
  String get _step => _steps[_i.clamp(0, _steps.length - 1)];

  bool get _canNext => switch (_step) {
        'goals' => _goalSel.isNotEmpty,
        'origin' => _origin != null,
        'region' => _region != null,
        'topics' => _topicSel.isNotEmpty,
        'locals' => _locals != null && (_locals == false || _country.text.trim().length > 1),
        _ => true,
      };

  Future<void> _next() async {
    final s = _step;
    if (s == 'language') await store.set('language', _lang);
    if (s == 'level') await store.set('level', _level);
    if (s == 'locals') {
      await store.set('askLocals', _locals == true ? {'country': _country.text.trim(), 'people': _people.text.trim()} : null);
    }
    if (_i < _steps.length - 1) {
      setState(() => _i++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await store.set('interests', [..._goalSel, ..._topicSel]);
    await store.set('goals', _goalSel.toList());
    await store.set('origin', _origin);
    await store.set('region', _region);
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

  void _back() {
    if (_i == 0) {
      Navigator.maybePop(context);
    } else {
      setState(() => _i--);
    }
  }

  @override
  void dispose() {
    _country.dispose();
    _people.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _steps.length;
    return Theme(
      data: buildTheme(false),
      child: Builder(builder: (context) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
                child: Row(children: [
                  RoundBtn(ZI.chev_left, size: 42, onTap: _back),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Row(children: [
                      for (var k = 0; k < total; k++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(color: k <= _i ? Zc.green : const Color(0xFFF1F1F1), borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                    ]),
                  ),
                ]),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.04, 0), end: Offset.zero).animate(a), child: c)),
                  child: KeyedSubtree(key: ValueKey(_step), child: _screen()),
                ),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: _buttons()),
            ]),
          ),
        );
      }),
    );
  }

  Widget _head(String t, [String? sub]) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: display(28, color: Zc.ink)),
          if (sub != null) ...[const SizedBox(height: 8), Text(sub, style: const TextStyle(color: Zc.nightMuted, fontSize: 15, height: 1.4))],
        ]),
      );

  Widget _screen() {
    switch (_step) {
      case 'goals':
        return _list('What brings you to ZuaLingo?', 'Pick everything that fits. We will shape the app around it.', _goals, _goalSel, multi: true);
      case 'origin':
        return _list('Where do you connect with Africa from?', 'This helps us show you the right things first.', _origins, {if (_origin != null) _origin!}, onPick: (id) => setState(() {
              _origin = id;
              if (id == 'curious') _region = null;
            }));
      case 'region':
        final t = switch (_origin) { 'africa' => 'Which part of Africa are you in?', 'diaspora' => 'Which part of Africa is home?', _ => 'Where do you want to go first?' };
        return _list(t, 'You can explore the rest any time.', _regions, {if (_region != null) _region!}, onPick: (id) => setState(() => _region = id));
      case 'language':
        final first = _regionLangs[_region] ?? const <String>[];
        final rest = languages.keys.where((l) => !first.contains(l)).toList();
        return ListView(padding: EdgeInsets.zero, children: [
          _head(_goalSel.contains('roots') ? 'Which language is yours?' : 'Which language do you want to learn?', first.isNotEmpty ? 'Suggested for your part of Africa come first.' : 'You can change it later in settings.'),
          for (final l in [...first, ...rest]) _langTile(l, suggested: first.contains(l)),
          const SizedBox(height: 12),
        ]);
      case 'level':
        return ListView(padding: EdgeInsets.zero, children: [
          _head('How much $_lang do you know?', 'No wrong answer. Nuru will start at your level.'),
          for (var k = 0; k < levels.length; k++) _tile(_Opt('$k', levels[k], [ZI.seed, ZI.leaf, ZI.comment, ZI.crown][k], levelHints[k]), _level == k, () => setState(() => _level = k)),
        ]);
      case 'topics':
        final seen = <String>{};
        final opts = [for (final g in _goalSel) ...(_topicSets[g] ?? const <_Opt>[])].where((o) => seen.add(o.id)).toList();
        return _list('What would you like to see first?', 'Pick a few. Your Home and Explore will start there.', opts, _topicSel, multi: true);
      case 'locals':
        return _localsStep();
      case 'location':
        return _plain(ZI.pin, 'Find Africa near you', 'Allow location so we can show places and people close to you, and weather when you plan a trip. We never share it.');
      default:
        return _notifyStep();
    }
  }

  Widget _list(String t, String sub, List<_Opt> opts, Set<String> sel, {bool multi = false, void Function(String)? onPick}) {
    return ListView(padding: EdgeInsets.zero, children: [
      _head(t, sub),
      for (final o in opts)
        _tile(o, sel.contains(o.id), () {
          if (onPick != null) {
            onPick(o.id);
          } else {
            setState(() => sel.contains(o.id) ? sel.remove(o.id) : sel.add(o.id));
          }
        }),
      const SizedBox(height: 12),
    ]);
  }

  Widget _tile(_Opt o, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Press(
          onTap: tap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: on ? const Color(0xFF2A1014) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? Zc.green : const Color(0xFFDDDDDD), width: on ? 1.6 : 1),
            ),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: on ? Zc.green : const Color(0xFFF1F1F1), borderRadius: BorderRadius.circular(14)),
                child: Icon(o.icon, size: 22, color: on ? Colors.white : Zc.ink),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.label, style: const TextStyle(color: Zc.ink, fontWeight: FontWeight.w600, fontSize: 15.5)),
                  if (o.sub != null) ...[const SizedBox(height: 2), Text(o.sub!, style: const TextStyle(color: Zc.nightMuted, fontSize: 13, height: 1.3))],
                ]),
              ),
              AnimatedOpacity(duration: const Duration(milliseconds: 200), opacity: on ? 1 : 0, child: const Icon(ZI.check_circle, color: Zc.green, size: 22)),
            ]),
          ),
        ),
      );

  Widget _langTile(String l, {bool suggested = false}) => _tile(_Opt(l, l, ZI.translate, languages[l]), _lang == l, () => setState(() => _lang = l));

  Widget _localsStep() {
    return ListView(padding: EdgeInsets.zero, children: [
      _head('Can travellers ask you about home?', 'People planning a trip love hearing from someone local. You only appear after you verify your ID, so travellers can trust you.'),
      _tile(const _Opt('y', 'Yes, I am happy to help', ZI.help, 'Travellers can send you questions'), _locals == true, () => setState(() => _locals = true)),
      _tile(const _Opt('n', 'Not right now', ZI.lock), _locals == false, () => setState(() => _locals = false)),
      if (_locals == true) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(children: [
            _field(_country, 'Your country', ZI.pin),
            const SizedBox(height: 10),
            _field(_people, 'Your people or tribe (optional)', ZI.users),
          ]),
        ),
      ],
      const SizedBox(height: 12),
    ]);
  }

  Widget _field(TextEditingController c, String hint, IconData icon) => TextField(
        controller: c,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(color: Zc.ink),
        decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Zc.nightMuted), prefixIcon: Icon(icon, color: Zc.nightMuted, size: 20), fillColor: Colors.white),
      );

  Widget _plain(IconData icon, String t, String sub) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Zc.ink, border: Border.all(color: Zc.green.withValues(alpha: .5)), boxShadow: [BoxShadow(color: Zc.green.withValues(alpha: .18), blurRadius: 40)]),
            child: Icon(icon, size: 44, color: Zc.green),
          ),
          const SizedBox(height: 28),
          Text(t, textAlign: TextAlign.center, style: display(26, color: Zc.ink)),
          const SizedBox(height: 12),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Zc.nightMuted, fontSize: 15, height: 1.5)),
        ]),
      );

  Widget _notifyStep() => ListView(padding: EdgeInsets.zero, children: [
        _head('Stay in the loop?', 'Choose what Nuru may tell you about. Turn any of it off later.'),
        for (final e in _notify.entries)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Zc.ink, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFDDDDDD))),
              child: Row(children: [
                Icon(e.key.startsWith('Learning') ? ZI.flame : e.key.startsWith('Places') ? ZI.pin : ZI.users, color: Zc.ink, size: 22),
                const SizedBox(width: 14),
                Expanded(child: Text(e.key, style: const TextStyle(color: Zc.ink, fontWeight: FontWeight.w600))),
                Switch(value: e.value, activeThumbColor: Colors.white, activeTrackColor: Zc.green, onChanged: (v) => setState(() => _notify[e.key] = v)),
              ]),
            ),
          ),
      ]);

  Widget _buttons() {
    final s = _step;
    if (s == 'location') {
      return Row(children: [
        Expanded(child: _grey('Maybe later', _next)),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: _white('Allow location', _location)),
      ]);
    }
    if (s == 'notify') {
      return Row(children: [
        Expanded(child: _grey('Not now', () => _notifications(false))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: _white('Turn on', () => _notifications(true))),
      ]);
    }
    return _white(s == 'goals' ? 'Continue' : 'Next', _canNext ? _next : null);
  }

  Widget _grey(String t, VoidCallback onTap) => Press(
        onTap: onTap,
        child: Container(height: 58, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFF1F1F1), borderRadius: BorderRadius.circular(29)), child: Text(t, style: const TextStyle(color: Zc.ink, fontWeight: FontWeight.w600, fontSize: 15))),
      );
  Widget _white(String t, VoidCallback? onTap) => Press(
        onTap: _busy ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: onTap == null ? const Color(0xFFE9E9E9) : Zc.green, borderRadius: BorderRadius.circular(29)),
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Zc.ink))
              : Text(t, style: TextStyle(color: onTap == null ? const Color(0xFF9A9A9A) : Colors.white, fontWeight: FontWeight.w700, fontSize: 15.5)),
        ),
      );
}
