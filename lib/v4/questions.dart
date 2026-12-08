import 'package:flutter/material.dart';
import 'art.dart';
import 'course_model.dart';
import 'icons.dart';
import 'shell.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';

class _Opt {
  final String id, label, icon;
  final String? sub;
  const _Opt(this.id, this.label, this.icon, [this.sub]);
}

const _goals = [
  _Opt('learn', 'Learn an African language', 'translate', 'Speak with real people, not just phrases'),
  _Opt('trip', 'Plan a trip to Africa', 'flight', 'Places, flights, hotels and local tips'),
  _Opt('roots', 'Reconnect with my roots', 'heart', 'My people, my language, my food'),
  _Opt('people', 'Meet people from Africa', 'people', 'Ask locals, follow travellers, make friends'),
  _Opt('food', 'Discover food and culture', 'pot', 'Cook, taste, dance and listen'),
  _Opt('build', 'See what Africa is building', 'lightning', 'Startups, AI and creators'),
];
const _origins = [
  _Opt('africa', 'I live in Africa', 'home'),
  _Opt('diaspora', 'I’m African, living abroad', 'globe'),
  _Opt('visit', 'I plan to visit Africa', 'flight'),
  _Opt('curious', 'I’m curious and learning', 'spark'),
];
const _regions = [
  _Opt('West Africa', 'West Africa', 'pin', 'Nigeria, Ghana, Senegal, Ivory Coast'),
  _Opt('East Africa', 'East Africa', 'pin', 'Kenya, Tanzania, Uganda, Rwanda'),
  _Opt('Southern Africa', 'Southern Africa', 'pin', 'South Africa, Zimbabwe, Botswana, Zambia'),
  _Opt('Horn', 'The Horn of Africa', 'pin', 'Ethiopia, Somalia, Eritrea'),
  _Opt('North', 'North Africa', 'pin', 'Morocco, Egypt, Tunisia, Algeria'),
  _Opt('Central Africa', 'Central Africa', 'pin', 'DR Congo, Cameroon, Gabon'),
];
const _levels = [
  _Opt('0', 'Brand new to it', 'spark', 'Start from hello'),
  _Opt('1', 'I know a few words', 'wave', 'Greetings, a few phrases'),
  _Opt('2', 'I can hold a chat', 'chat', 'Simple conversations'),
  _Opt('3', 'I’m fluent, I want depth', 'crown', 'Proverbs, culture, nuance'),
];
const _minutes = [
  _Opt('5', '5 minutes a day', 'clock', 'Casual'),
  _Opt('10', '10 minutes a day', 'clock', 'Steady · most popular'),
  _Opt('15', '15 minutes a day', 'flame', 'Serious'),
  _Opt('20', '20 minutes a day', 'trophy', 'Intense'),
];
const _topicSets = {
  'learn': [_Opt('greet', 'Greetings and daily talk', 'chat'), _Opt('travel', 'Phrases for travel', 'flight'), _Opt('work', 'Language for work', 'doc'), _Opt('proverb', 'Proverbs and sayings', 'bookmark')],
  'trip': [_Opt('safari', 'Safari and wildlife', 'globe'), _Opt('beach', 'Beaches and islands', 'drop'), _Opt('history', 'History and heritage', 'scroll'), _Opt('fest', 'Festivals and events', 'cal')],
  'roots': [_Opt('tribe', 'The story of my people', 'people'), _Opt('family', 'Words for my family', 'heart'), _Opt('music', 'Music and dance', 'drum')],
  'people': [_Opt('ask', 'Asking locals', 'help'), _Opt('moments', 'Travel moments', 'camera')],
  'food': [_Opt('cook', 'Cooking African dishes', 'pot'), _Opt('street', 'Street food', 'heart'), _Opt('fashion', 'Fashion and style', 'star')],
  'build': [_Opt('startup', 'Startups and fintech', 'lightning'), _Opt('ai', 'AI and technology', 'spark')],
};

class Questions extends StatefulWidget {
  const Questions({super.key});
  @override
  State<Questions> createState() => _QuestionsState();
}

class _QuestionsState extends State<Questions> {
  final _goalSel = <String>{}, _topicSel = <String>{};
  String? _origin, _region;
  String _lang = '';
  int _level = -1, _mins = 10;
  String _name = '', _user = '';
  int _i = 0;
  final _notify = {'Lesson reminders': true, 'Moments from people I follow': true, 'Places and events': true};

  bool get _wantsLanguage => _goalSel.contains('learn') || _goalSel.contains('roots');
  List<String> get _steps => [
        'name',
        'goals',
        'origin',
        if (_origin != null && _origin != 'curious') 'region',
        if (_wantsLanguage) ...['language', 'level', 'minutes'],
        'topics',
        'notify',
      ];
  String get _step => _steps[_i.clamp(0, _steps.length - 1)];

  bool get _canNext => switch (_step) {
        'name' => _name.trim().length > 1,
        'goals' => _goalSel.isNotEmpty,
        'origin' => _origin != null,
        'region' => _region != null,
        'language' => _lang.isNotEmpty,
        'level' => _level >= 0,
        'topics' => _topicSel.isNotEmpty,
        _ => true,
      };

  void _next() {
    if (_i < _steps.length - 1) {
      setState(() => _i++);
      return;
    }
    app.set(() {
      app.name = _name.trim();
      if (_user.trim().isNotEmpty) app.username = _user.trim().replaceAll('@', '').toLowerCase();
      if (_lang.isNotEmpty) app.lang = _lang;
      app.level = _level < 0 ? 0 : _level;
      app.dailyMins = _mins;
      app.done = 0;
      app.goals = {..._goalSel};
      app.topics = {..._topicSel};
      app.onboarded = true;
      app.toggles['streak'] = _notify['Lesson reminders']!;
      app.toggles['social'] = _notify['Moments from people I follow']!;
      app.toggles['places'] = _notify['Places and events']!;
    });
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const _Welcome()));
  }

  @override
  Widget build(BuildContext context) {
    final n = _steps.length;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 20, 0),
            child: Row(children: [
              if (_i > 0) RoundBtn('back', onTap: () => setState(() => _i--)) else const SizedBox(width: 44, height: 44),
              const SizedBox(width: 12),
              Expanded(child: Bar((_i + 1) / n, h: 8)),
              const SizedBox(width: 12),
              Text('${_i + 1}/$n', style: t(13, w: FontWeight.w700, c: Z.muted)),
            ]),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.05, 0), end: Offset.zero).animate(a), child: c)),
              child: KeyedSubtree(key: ValueKey(_step), child: _body()),
            ),
          ),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(24, 6, 24, 14), child: ZButton(_i == n - 1 ? 'Finish' : 'Continue', onTap: _canNext ? _next : null))),
        ]),
      ),
    );
  }

  Widget _head(String title, String sub) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 30, height: 30, decoration: const BoxDecoration(color: Z.navy, shape: BoxShape.circle), alignment: Alignment.center, child: const NuruFace(size: 20, glow: .5)),
            const SizedBox(width: 8),
            Text('Nuru asks', style: t(12, w: FontWeight.w700, c: Z.leaf)),
          ]),
          const SizedBox(height: 12),
          Text(title, style: t(26, w: FontWeight.w800, c: Z.navy, h: 1.18, ls: -.6)),
          const SizedBox(height: 8),
          Text(sub, style: t(14, c: Z.slate, w: FontWeight.w400, h: 1.5)),
        ]),
      );

  Widget _tile(_Opt o, bool on, VoidCallback onTap, {String? lead}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Tap(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: on ? Z.mintSoft : Colors.white, borderRadius: Z.r20, border: Border.all(color: on ? Z.forest : Z.border, width: on ? 1.8 : 1.2)),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: on ? Colors.white : Z.mintPale, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: lead != null ? Text(lead, style: const TextStyle(fontSize: 22)) : ZIcon(o.icon, size: 20, color: Z.forest),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.label, style: t(15, w: FontWeight.w700)),
                  if (o.sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(o.sub!, style: t(12, c: Z.muted))),
                ]),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: on ? Z.forest : Colors.white, shape: BoxShape.circle, border: Border.all(color: on ? Z.forest : Z.border, width: 1.6)),
                alignment: Alignment.center,
                child: on ? const ZIcon('check', size: 13, color: Colors.white, stroke: 3) : null,
              ),
            ]),
          ),
        ),
      );

  Widget _list(String title, String sub, List<Widget> tiles) => ListView(padding: const EdgeInsets.symmetric(horizontal: 20), children: [_head(title, sub), ...tiles]);

  Widget _body() {
    switch (_step) {
      case 'name':
        return ListView(padding: const EdgeInsets.symmetric(horizontal: 24), children: [
          _head('First, what should we call you?', 'Nuru will greet you by name in every language you learn.'),
          ZField('Your name', 'e.g. Amara', icon: 'user', onChanged: (v) => setState(() => _name = v)),
          const SizedBox(height: 16),
          ZField('Username', 'e.g. amara.travels', icon: 'at', onChanged: (v) => setState(() => _user = v)),
          if (_name.trim().length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Z.mintSoft, borderRadius: Z.r20),
                child: Text('Sannu, ${_name.trim().split(' ').first}! · Jambo, ${_name.trim().split(' ').first}! · Sawubona, ${_name.trim().split(' ').first}!', style: t(14, w: FontWeight.w700, c: Z.forest)),
              ),
            ),
        ]);
      case 'goals':
        return _list('What brings you to Zualingo?', 'Pick everything that fits. We’ll shape the app around you.', [
          for (final o in _goals) _tile(o, _goalSel.contains(o.id), () => setState(() => _goalSel.contains(o.id) ? _goalSel.remove(o.id) : _goalSel.add(o.id))),
        ]);
      case 'origin':
        return _list('Where do you connect with Africa from?', 'This helps us show you the right things first.', [
          for (final o in _origins) _tile(o, _origin == o.id, () => setState(() => _origin = o.id)),
        ]);
      case 'region':
        final title = switch (_origin) { 'africa' => 'Which part of Africa are you in?', 'diaspora' => 'Which part of Africa is home?', _ => 'Where do you want to go first?' };
        return _list(title, 'We’ll suggest languages and places from there first.', [
          for (final o in _regions) _tile(o, _region == o.id, () => setState(() => _region = o.id)),
        ]);
      case 'language':
        final first = [for (final l in languages) if (l.region == _region) l];
        final ordered = [...first, ...languages.where((l) => !first.contains(l))];
        return _list(_goalSel.contains('roots') ? 'Which language is yours?' : 'Which language do you want to learn?', 'Your lessons will be in this language. You can switch any time in your profile.', [
          for (final l in ordered)
            Opacity(
              opacity: l.ready ? 1 : .55,
              child: _tile(_Opt(l.code, l.name, 'globe', l.ready ? '${l.native} · ${l.region}' : '${l.native} · coming soon'), _lang == l.code, l.ready ? () => setState(() => _lang = l.code) : () {}, lead: l.flag),
            ),
        ]);
      case 'level':
        final name = langOf(_lang).name;
        return _list('How much $name do you know?', 'No wrong answer. Nuru starts exactly where you are.', [
          for (final o in _levels) _tile(o, _level == int.parse(o.id), () => setState(() => _level = int.parse(o.id))),
        ]);
      case 'minutes':
        return _list('How much time can you give each day?', 'Small and steady beats big and rare. You can change this later.', [
          for (final o in _minutes) _tile(o, _mins == int.parse(o.id), () => setState(() => _mins = int.parse(o.id))),
        ]);
      case 'topics':
        final opts = <_Opt>[for (final g in (_goalSel.isEmpty ? _topicSets.keys : _goalSel)) ...?_topicSets[g]];
        return _list('What would you like to see first?', 'Pick a few. Your Home and Explore start there.', [
          for (final o in opts) _tile(o, _topicSel.contains(o.id), () => setState(() => _topicSel.contains(o.id) ? _topicSel.remove(o.id) : _topicSel.add(o.id))),
        ]);
      default:
        return _list('Can Nuru keep you in the loop?', 'Only what you choose. Turn any of it off later in your profile.', [
          for (final k in _notify.keys)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
              child: SetRow(k == 'Lesson reminders' ? 'bell' : (k.startsWith('Moments') ? 'camera' : 'pin'), k, on: _notify[k], onToggle: (v) => setState(() => _notify[k] = v)),
            ),
        ]);
    }
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();
  @override
  Widget build(BuildContext context) {
    final l = app.language;
    final first = app.name.split(' ').first;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.3), radius: 1.1, colors: [Color(0xFF14403A), Color(0xFF0B1930)])),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(children: [
              const Spacer(),
              SizedBox(
                width: 220,
                height: 220,
                child: Stack(alignment: Alignment.center, children: [
                  for (final r in [220.0, 170.0]) Container(width: r, height: r, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Z.glow.withValues(alpha: r == 220 ? .14 : .26)))),
                  const NuruFace(size: 130),
                ]),
              ),
              const SizedBox(height: 26),
              Text('${hello[l.code] ?? 'Welcome'}, $first.', textAlign: TextAlign.center, style: t(30, w: FontWeight.w800, c: Colors.white)),
              const SizedBox(height: 10),
              Text(app.goals.contains('learn') || app.goals.contains('roots') ? 'Your ${l.name} journey starts today. I picked Lesson 1 for you: ${app.course?.lessons.first.title ?? 'Greetings'}.' : 'I’ve shaped Zualingo around you. Let’s go and see Africa.', textAlign: TextAlign.center, style: t(15, c: Colors.white70, h: 1.5)),
              const Spacer(),
              Tap(
                onTap: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const ZShell()), (_) => false),
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(color: Z.glow, borderRadius: BorderRadius.circular(40), boxShadow: [BoxShadow(color: Z.glow.withValues(alpha: .45), blurRadius: 24)]),
                  alignment: Alignment.center,
                  child: Text('Let’s go', style: t(16, w: FontWeight.w800, c: Z.navy)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
