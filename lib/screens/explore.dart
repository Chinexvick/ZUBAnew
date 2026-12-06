import 'dart:math';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../ui/cards.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'place.dart';
import 'posts.dart';
import 'shell.dart';

/// Home's search bar bumps this, and Explore opens with the keyboard up.
final exploreFocus = ValueNotifier<int>(0);

const _chips = [
  ['all', 'All'],
  ['place', 'Places'],
  ['food', 'Food'],
  ['tribe', 'People'],
  ['cook', 'Cook along'],
  ['travel', 'Travel'],
  ['innovation', 'Built in Africa'],
  ['culture', 'Culture'],
  ['posts', 'Community'],
];

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _chip = 'all', _q = '';
  final _search = TextEditingController();
  final _focus = FocusNode();
  Map? _home;
  Object? _err;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    exploreFocus.addListener(_onFocus);
    _loadHome();
  }

  @override
  void dispose() {
    exploreFocus.removeListener(_onFocus);
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() => _focus.requestFocus();

  Future<void> _loadHome() async {
    try {
      final r = await api.get('/zl/explore');
      if (mounted) setState(() {
        _home = r;
        _err = null;
      });
    } catch (e) {
      if (mounted) setState(() => _err = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final searching = _q.isNotEmpty;
    return SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TopBar(
          title: Text('Explore', style: display(32, color: p.text)),
          actions: [RoundBtn(ZI.map, onTap: () => Navigator.of(context).push(fade(const MapScreen())))],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: SearchBox(controller: _search, focus: _focus, hint: 'Search places, dishes, people, videos', onChanged: (v) => setState(() => _q = v.trim())),
        ),
        SizedBox(
          height: 56,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            scrollDirection: Axis.horizontal,
            itemCount: _chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Chip2(_chips[i][1], on: _chip == _chips[i][0], onTap: () => setState(() => _chip = _chips[i][0])),
          ),
        ),
        Expanded(
          child: searching
              ? _Results(key: ValueKey('q$_q$_chip'), q: _q, chip: _chip)
              : _chip == 'all'
                  ? (_loading ? const Loading() : _err != null && _home == null ? ErrorView(_err!, _loadHome) : _AllView(home: _home!, onRefresh: _loadHome, onMore: (c) => setState(() => _chip = c)))
                  : _chip == 'posts'
                      ? const CommunityFeed()
                      : _Narrow(key: ValueKey(_chip), chip: _chip),
        ),
      ]),
    );
  }
}

/// A search field in the app's own style: glass pill, custom icon, clear button.
class SearchBox extends StatelessWidget {
  final TextEditingController? controller;
  final FocusNode? focus;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool readOnly;
  const SearchBox({super.key, this.controller, this.focus, required this.hint, this.onChanged, this.onTap, this.readOnly = false});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final box = Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(26), border: Border.all(color: p.line)),
      child: Row(children: [
        Icon(ZI.search, size: 21, color: p.sub),
        const SizedBox(width: 10),
        Expanded(
          child: readOnly
              ? Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.sub, fontSize: 15.5))
              : TextField(controller: controller, focusNode: focus, onChanged: onChanged, textInputAction: TextInputAction.search, style: TextStyle(color: p.text, fontSize: 15.5), decoration: InputDecoration(isDense: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: hint, hintStyle: TextStyle(color: p.sub, fontSize: 15.5))),
        ),
        if (!readOnly && controller != null)
          ListenableBuilder(listenable: controller!, builder: (_, __) => controller!.text.isEmpty ? const SizedBox() : GestureDetector(onTap: () { controller!.clear(); onChanged?.call(''); }, child: Icon(ZI.cancel, size: 20, color: p.sub))),
      ]),
    );
    return readOnly ? Press(onTap: onTap, scale: .98, child: box) : box;
  }
}

/// First page: everything, in one slow, calm scroll. Order and picks change every time it opens.
class _AllView extends StatelessWidget {
  final Map home;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onMore;
  const _AllView({required this.home, required this.onRefresh, required this.onMore});

  List<Map> _l(dynamic x) => ((x as List?) ?? []).cast<Map>();

  /// Takes one from each list in turn, so places, dishes, videos and people are mixed instead of grouped.
  List<Map> _mix(List<List<Map>> lists) {
    final out = <Map>[], seen = <String>{};
    for (var i = 0; i < 12; i++) {
      for (final l in lists) {
        if (i < l.length && seen.add('${l[i]['type']}:${l[i]['id']}')) out.add(l[i]);
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final hero = _l(home['hero']);
    final v = (home['videos'] as Map?) ?? {};
    Widget more(String t, String chip, List<Map> items, Widget Function(Map) tile, double h) {
      if (items.isEmpty) return const SizedBox();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionTitle(t, action: 'See all', onAction: () => onMore(chip)),
        Rail(height: h, children: [for (final c in items) tile(c)]),
      ]);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(padding: const EdgeInsets.only(bottom: navSpace + 20), children: [
        if (hero.isNotEmpty) HeroPager(items: hero),
        more('The people', 'tribe', _l(home['tribes']), (c) => PeopleDot(c), 118),
        const SectionTitle('For you'),
        Mosaic(_mix([_l(home['places']), _l(home['foods']), _l(v['cook']), _l(v['travel']), _l(home['tribes']), _l(v['innovation']), _l(v['culture'])])),
        SectionTitle('From the community', action: 'See all', onAction: () => onMore('posts')),
        const CommunityPreview(),
      ]),
    );
  }
}

/// Swipeable "today" cards, each one a real story, with page dots.
class HeroPager extends StatefulWidget {
  final List<Map> items;
  const HeroPager({super.key, required this.items});
  @override
  State<HeroPager> createState() => _HeroPagerState();
}

class _HeroPagerState extends State<HeroPager> {
  final _pc = PageController(viewportFraction: .9);
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final w = MediaQuery.sizeOf(context).width * .9;
    return Column(children: [
      SizedBox(
        height: w / 1.45,
        child: PageView.builder(
          controller: _pc,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: StoryCard(widget.items[i], aspect: 1.45, large: true)),
        ),
      ),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 0; k < widget.items.length; k++) AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3), width: k == _i ? 20 : 6, height: 6, decoration: BoxDecoration(color: k == _i ? (p.dark ? Zc.lime : Zc.green) : p.line, borderRadius: BorderRadius.circular(3))),
      ]),
    ]);
  }
}

/// One chip, as a two-column grid (or a single column for videos), loading more as you scroll.
class _Narrow extends StatefulWidget {
  final String chip;
  const _Narrow({super.key, required this.chip});
  @override
  State<_Narrow> createState() => _NarrowState();
}

class _NarrowState extends State<_Narrow> {
  final _items = <Map>[];
  final _sc = ScrollController();
  final _seed = Random().nextInt(900) + 1;
  int? _page = 0;
  bool _busy = false;
  Object? _err;

  bool get _video => const ['cook', 'travel', 'innovation', 'culture'].contains(widget.chip);

  @override
  void initState() {
    super.initState();
    _sc.addListener(() {
      if (_sc.position.pixels > _sc.position.maxScrollExtent - 600) _more();
    });
    _more();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _more() async {
    if (_busy || _page == null) return;
    setState(() => _busy = true);
    try {
      final type = _video ? 'video' : widget.chip;
      final cat = _video ? (widget.chip == 'cook' ? 'food' : widget.chip) : '';
      final r = await api.get('/zl/list?type=$type&cat=$cat&page=$_page&seed=$_seed');
      if (!mounted) return;
      setState(() {
        _items.addAll((r['items'] as List).cast<Map>());
        _page = r['next'];
        _err = null;
      });
    } catch (e) {
      if (mounted) setState(() => _err = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (_items.isEmpty) {
      if (_busy) return const Loading();
      if (_err != null) return ErrorView(_err!, _more);
      return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text(widget.chip == 'place' ? 'Places are being given their photos and stories one by one. Check back soon.' : 'Nothing here yet.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4))));
    }
    final pad = EdgeInsets.fromLTRB(20, 6, 20, navSpace + 20);
    if (_video) {
      return ListView.separated(controller: _sc, padding: pad, itemCount: _items.length + (_busy ? 1 : 0), separatorBuilder: (_, __) => const SizedBox(height: 20), itemBuilder: (_, i) => i >= _items.length ? const Loading() : VideoTile(_items[i]));
    }
    return GridView.builder(
      controller: _sc,
      padding: pad,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05),
      itemCount: _items.length,
      itemBuilder: (_, i) => StoryCard(_items[i], aspect: 1.05),
    );
  }
}

/// Search: results from every kind of thing, grouped, or only the chosen kind.
class _Results extends StatefulWidget {
  final String q, chip;
  const _Results({super.key, required this.q, required this.chip});
  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  Map<String, List<Map>>? _r;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), _go);
  }

  Future<void> _go() async {
    if (!mounted) return;
    final q = Uri.encodeComponent(widget.q);
    final types = ['place', 'food', 'tribe', 'video'];
    try {
      final out = await Future.wait(types.map((t) => api.get('/zl/list?type=$t&q=$q&page=0').then((r) => (r['items'] as List).cast<Map>()).catchError((_) => <Map>[])));
      if (mounted) setState(() => _r = {for (var i = 0; i < types.length; i++) types[i]: out[i]});
    } catch (_) {
      if (mounted) setState(() => _r = {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (_r == null) return const Loading();
    final total = _r!.values.fold<int>(0, (a, b) => a + b.length);
    if (total == 0) return Center(child: Padding(padding: const EdgeInsets.all(40), child: Text('Nothing found for "${widget.q}". Try a country, a dish, or a people.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4))));
    Widget sec(String t, String k, Widget Function(Map) tile, double h) => (_r![k] ?? []).isEmpty ? const SizedBox() : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SectionTitle(t), Rail(height: h, children: [for (final c in _r![k]!) tile(c)])]);
    return ListView(padding: const EdgeInsets.only(bottom: navSpace + 20), children: [
      sec('Places', 'place', (c) => StoryCard(c, width: 230, aspect: 1.5), 150),
      sec('Dishes', 'food', (c) => StoryCard(c, width: 230, aspect: 1.5), 150),
      sec('People', 'tribe', (c) => PeopleDot(c), 118),
      sec('Videos', 'video', (c) => VideoTile(c, width: 250), 212),
    ]);
  }
}

/// A few community posts at the bottom of the first page.
class CommunityPreview extends StatelessWidget {
  const CommunityPreview({super.key});
  @override
  Widget build(BuildContext context) => const CommunityFeed(limit: 4, shrink: true);
}

/// Posts from people, shuffled every time so it is never the same feed twice. Anyone can post, no trip needed.
class CommunityFeed extends StatefulWidget {
  final int limit;
  final bool shrink;
  const CommunityFeed({super.key, this.limit = 12, this.shrink = false});
  @override
  State<CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends State<CommunityFeed> {
  List _posts = [];
  Map _who = {}, _extras = {};
  bool _loading = true;
  Object? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/feed?n=50&mix=1');
      final posts = ((r['posts'] as List)..shuffle(Random())).take(widget.limit).toList();
      final ids = posts.map((x) => x['id']).join(',');
      final ex = ids.isEmpty ? {'extras': {}} : await api.get('/zl/post-extras?ids=${Uri.encodeComponent(ids)}');
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _who = r['who'] ?? {};
        _extras = ex['extras'] ?? {};
        _err = null;
      });
    } catch (e) {
      if (mounted) setState(() => _err = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final share = Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Pill('Share something', icon: ZI.edit, outline: true, height: 50, onTap: () async {
        final ok = await Navigator.of(context).push(fade(const NewPostScreen()));
        if (ok == true) _load();
      }),
    );
    final body = <Widget>[
      share,
      if (_loading) const Padding(padding: EdgeInsets.all(30), child: Loading()),
      if (_err != null && _posts.isEmpty) Padding(padding: const EdgeInsets.all(20), child: ErrorView(_err!, _load)),
      if (!_loading && _err == null && _posts.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Text('No posts yet. Share what you are building, cooking or exploring.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4))),
      for (final x in _posts) PostCard(post: x, who: _who, extra: _extras[x['id']]),
    ];
    if (widget.shrink) return Column(children: body);
    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.only(bottom: navSpace + 20), children: body));
  }
}

/// Two columns of cards with alternating heights, like a Pinterest board. Heights stay modest, never tall.
class Mosaic extends StatelessWidget {
  final List<Map> items;
  const Mosaic(this.items);
  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.sizeOf(context).width - 40 - 12) / 2;
    final cols = [<Widget>[], <Widget>[]];
    for (var i = 0; i < items.length; i++) {
      final c = i % 2, row = i ~/ 2;
      final aspect = ((row + c) % 2 == 0) ? 1.0 : 1.3;
      cols[c].add(Padding(padding: const EdgeInsets.only(bottom: 12), child: StoryCard(items[i], width: w, aspect: aspect)));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: cols[0]),
        const SizedBox(width: 12),
        Column(children: cols[1]),
      ]),
    );
  }
}
