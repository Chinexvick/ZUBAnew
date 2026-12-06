import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/cards.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'explore.dart';
import 'kyc.dart';
import 'locals.dart';
import 'nuru.dart';
import 'shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map? _home, _ex;

  @override
  void initState() {
    super.initState();
    _load();
    // First time in: offer ID verification once. It can always be skipped and done later.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Someone who chose "I can help travellers" during setup is registered as a local now that they have an account.
      final al = store.prefs['askLocals'];
      if (al is Map && api.signedIn) {
        try {
          await api.post('/zl/locals/opt', {'on': true, 'country': al['country'], 'people': al['people']});
          await store.set('askLocals', true);
        } catch (_) {}
      }
      if (store.prefs['kyc'] == 'none' && store.prefs['kycAsked'] != true && mounted) {
        await store.set('kycAsked', true);
        if (mounted) Navigator.of(context).push(fade(const KycIntro()));
      }
    });
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([api.get('/zl/home').catchError((_) => <String, dynamic>{}), api.get('/zl/explore')]);
      if (mounted) setState(() {
        _home = r[0];
        _ex = r[1];
      });
    } catch (_) {}
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  List<Map> _l(dynamic x) => ((x as List?) ?? []).cast<Map>();

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final ex = _ex;
    final v = (ex?['videos'] as Map?) ?? {};
    final needKyc = store.prefs['kyc'] == 'none';
    Widget section(String t, String chip, List<Map> items, Widget Function(Map) tile, double h) => items.isEmpty
        ? const SizedBox()
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(t, action: 'See all', onAction: () {
              Shell.of(context)?.go(1);
            }),
            Rail(height: h, children: [for (final c in items) tile(c)]),
          ]);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.only(bottom: navSpace + 20), children: [
          TopBar(
            title: ListenableBuilder(
              listenable: store,
              builder: (_, __) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: TextStyle(color: p.sub, fontSize: 14, fontWeight: FontWeight.w500)),
                Text(store.firstName, style: display(28, color: p.text)),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: SearchBox(hint: 'Search places, dishes, people, videos', readOnly: true, onTap: () {
              Shell.of(context)?.go(1);
              exploreFocus.value++;
            }),
          ),
          if (needKyc)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Press(
                onTap: () async {
                  await Navigator.of(context).push(fade(const KycIntro()));
                  if (mounted) setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.dark ? Zc.lime.withValues(alpha: .35) : Zc.leaf.withValues(alpha: .45))),
                  child: Row(children: [
                    Icon(ZI.shield_check, color: p.dark ? Zc.lime : Zc.green),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Verify your ID', style: TextStyle(color: p.text, fontWeight: FontWeight.w700)), Text('Get a verified badge. Takes about a minute.', style: TextStyle(color: p.sub, fontSize: 13))])),
                    Icon(ZI.chev_right, color: p.sub, size: 20),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (ex == null) const Padding(padding: EdgeInsets.all(60), child: Loading()) else if (_l(ex['hero']).isNotEmpty) HeroPager(items: _l(ex['hero'])),
          const SizedBox(height: 22),
          _quick(context),
          const SizedBox(height: 4),
          _learnCard(context),
          if (ex != null) ...[
            section('Cook along', 'cook', _l(v['cook']), (c) => VideoTile(c, width: 250), 212),
            section('Places with a story', 'place', _l(ex['places']), (c) => StoryCard(c, width: 250, aspect: 1.55), 218),
            section('The people', 'tribe', _l(ex['tribes']), (c) => PeopleDot(c), 118),
            section('Built in Africa', 'innovation', _l(v['innovation']), (c) => VideoTile(c, width: 250), 212),
            const SectionTitle('From the community'),
            const CommunityFeed(limit: 3, shrink: true),
          ],
        ]),
      ),
    );
  }

  /// Four things people do most, each with a custom icon.
  Widget _quick(BuildContext context) {
    final p = context.p;
    final items = <(IconData, String, VoidCallback)>[
      (ZI.learn, 'Learn', () => Shell.of(context)?.go(3)),
      (ZI.wallet, 'Pay bills', () => Shell.of(context)?.go(4)),
      (ZI.flight, 'Flights', () => Shell.of(context)?.go(2)),
      (ZI.users, 'Ask locals', () => Navigator.of(context).push(fade(const AskLocalsScreen()))),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: [
        for (final i in items)
          Expanded(
            child: Press(
              onTap: i.$3,
              child: Column(children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.line)),
                  child: Icon(i.$1, size: 27, color: p.dark ? Zc.lime : Zc.green),
                ),
                const SizedBox(height: 8),
                Text(i.$2, style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _learnCard(BuildContext context) {
    final p = context.p;
    final streak = (_home?['activeDays'] ?? 0) as int;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
      child: Press(
        onTap: () => Shell.of(context)?.go(3),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: p.dark ? const [Color(0xFF3A0A12), Color(0xFF0F2214)] : const [Color(0xFFAD081B), Color(0xFFE60023)]),
          ),
          child: ListenableBuilder(
            listenable: store,
            builder: (_, __) => Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), shape: BoxShape.circle), child: const Icon(ZI.flame, color: Zc.lime)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(streak > 0 ? '$streak day streak' : 'Today\'s lesson', style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('Keep going with ${store.language}', style: display(19, color: Colors.white)),
              ])),
              const Icon(ZI.arrow_right, color: Colors.white70),
            ]),
          ),
        ),
      ),
    );
  }
}
