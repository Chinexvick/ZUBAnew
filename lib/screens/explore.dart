import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api.dart';
import '../core/places.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'place.dart';
import 'posts.dart';
import 'shell.dart';

const _tabs = [
  ['mix', 'For you'],
  ['travellers', 'Travellers'],
  ['places', 'Places'],
  ['people', 'People'],
  ['food', 'Food'],
  ['culture', 'Culture'],
];

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _tab = 'mix';
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        TopBar(
          title: Text('Explore', style: display(34, color: p.text)),
          actions: [RoundBtn(Icons.map_outlined, onTap: () => Navigator.of(context).push(fade(const MapScreen())))],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: TextField(
            onChanged: (v) => setState(() {
              _q = v.trim().toLowerCase();
              if (_q.isNotEmpty) _tab = 'places';
            }),
            decoration: InputDecoration(
              hintText: 'Search 700+ places in Africa',
              prefixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: p.line)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide(color: p.line)),
            ),
          ),
        ),
        SizedBox(
          height: 58,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            scrollDirection: Axis.horizontal,
            itemCount: _tabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Chip2(_tabs[i][1], on: _tab == _tabs[i][0], onTap: () => setState(() => _tab = _tabs[i][0])),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _tab == 'places'
                ? PlacesGrid(key: ValueKey('places$_q'), q: _q)
                : _tab == 'travellers'
                    ? const TravellersFeed(key: ValueKey('trav'))
                    : PhotoFeed(key: ValueKey(_tab), topic: _tab),
          ),
        ),
      ]),
    );
  }
}

/// Unsplash photos of African people, places and food, each with a story and photographer credit.
class PhotoFeed extends StatefulWidget {
  final String topic;
  const PhotoFeed({super.key, required this.topic});
  @override
  State<PhotoFeed> createState() => _PhotoFeedState();
}

class _PhotoFeedState extends State<PhotoFeed> {
  final _items = <Map>[];
  int _next = 0;
  bool _loading = false, _end = false;
  Object? _err;
  final _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    _more();
    _sc.addListener(() {
      if (_sc.position.pixels > _sc.position.maxScrollExtent - 1200) _more();
    });
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _more() async {
    if (_loading || _end) return;
    setState(() => _loading = true);
    try {
      final r = await api.get('/zl/discover?topic=${widget.topic}&page=$_next');
      final list = (r['photos'] as List).cast<Map>();
      final seen = _items.map((e) => e['id']).toSet();
      setState(() {
        _items.addAll(list.where((x) => !seen.contains(x['id'])));
        _next = r['next'];
        _end = list.isEmpty;
        _err = null;
      });
    } catch (e) {
      setState(() => _err = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _next = 0;
      _end = false;
    });
    await _more();
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty && _err != null) return ErrorView(_err!, _more);
    if (_items.isEmpty) return const Loading(label: 'Finding beautiful moments…');
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _sc,
        padding: const EdgeInsets.only(top: 6, bottom: 120),
        itemCount: _items.length + 1,
        itemBuilder: (_, i) => i == _items.length ? (_loading ? const Padding(padding: EdgeInsets.all(24), child: Loading()) : const SizedBox(height: 40)) : PhotoCard(photo: _items[i]),
      ),
    );
  }
}

class PhotoCard extends StatefulWidget {
  final Map photo;
  const PhotoCard({super.key, required this.photo});
  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<PhotoCard> {
  late Map ph = Map.of(widget.photo);
  bool _open = false, _burst = false;

  Future<void> _like() async {
    final was = ph['liked'] == true;
    setState(() {
      ph['liked'] = !was;
      ph['likes'] = (ph['likes'] ?? 0) + (was ? -1 : 1);
      if (!was) _burst = true;
    });
    if (!was) Future.delayed(const Duration(milliseconds: 700), () => mounted ? setState(() => _burst = false) : null);
    try {
      final r = await api.post('/zl/photo/like', {'photo': ph['id']});
      setState(() {
        ph['liked'] = r['liked'];
        ph['likes'] = r['likes'];
      });
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final story = ph['story'] as Map?;
    final by = ph['by'] as Map;
    final ratio = ((ph['w'] ?? 4) / (ph['h'] ?? 5)).clamp(.62, 1.2).toDouble();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onDoubleTap: ph['liked'] == true ? null : _like,
          onTap: () => _openFull(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AspectRatio(
              aspectRatio: ratio,
              child: Stack(fit: StackFit.expand, children: [
                Hero(tag: 'ph-${ph['id']}', child: NetImg(ph['img'], placeholder: _hex(ph['color']))),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black38, Colors.transparent, Colors.black87], stops: [0, .3, 1]))),
                // credit the photographer, always
                Positioned(
                  left: 12,
                  top: 12,
                  right: 12,
                  child: Row(children: [
                    Press(
                      onTap: () => launchUrl(Uri.parse(by['link']), mode: LaunchMode.externalApplication),
                      child: Glass(
                        radius: 30,
                        padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                        tint: Colors.black26,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Avatar(by['photo'], by['name'] ?? '', size: 28),
                          const SizedBox(width: 8),
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(by['name'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                            const Text('on Unsplash', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                          ]),
                        ]),
                      ),
                    ),
                  ]),
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 16,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if ((ph['place'] ?? story?['country'] ?? '').toString().isNotEmpty)
                      Row(children: [
                        const Icon(Icons.place_rounded, color: Colors.white70, size: 14),
                        const SizedBox(width: 3),
                        Flexible(child: Text((ph['place'] as String?)?.isNotEmpty == true ? ph['place'] : story?['country'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
                      ]),
                    Text(story?['title'] ?? _cap(ph['alt'] ?? ''), maxLines: 2, overflow: TextOverflow.ellipsis, style: display(28, italic: true, color: Colors.white)),
                  ]),
                ),
                Center(
                  child: AnimatedScale(
                    scale: _burst ? 1 : 0,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.elasticOut,
                    child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 96, shadows: [Shadow(color: Colors.black38, blurRadius: 20)]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Row(children: [
            _act(ph['liked'] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, '${ph['likes'] ?? 0}', _like, color: ph['liked'] == true ? Zc.danger : null),
            _act(Icons.mode_comment_outlined, '${ph['comments'] ?? 0}', () => _comments(context)),
            _act(Icons.ios_share_rounded, '', () {
              SharePlus.instance.share(ShareParams(text: '${story?['title'] ?? 'Africa'} 🌍\nPhoto by ${by['name']} on Unsplash\n${ph['link']}'));
              api.post('/zl/photo/use', {'photo': ph['id']}).catchError((_) => null);
            }),
            const Spacer(),
            if (story != null)
              Press(
                onTap: () => setState(() => _open = !_open),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Icon(Icons.auto_stories_rounded, size: 16, color: p.text),
                    const SizedBox(width: 6),
                    Text(_open ? 'Hide story' : 'The story', style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13)),
                  ]),
                ),
              ),
          ]),
        ),
        if (story != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Text(story['caption'] ?? '', style: TextStyle(color: p.text, fontSize: 15, height: 1.45)),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          child: _open && story != null
              ? Container(
                  margin: const EdgeInsets.fromLTRB(0, 10, 0, 0),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.line)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('History & culture', style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .8)),
                    const SizedBox(height: 6),
                    Text(story['history'] ?? '', style: TextStyle(color: p.text, height: 1.55)),
                  ]),
                )
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }

  Widget _act(IconData i, String n, VoidCallback onTap, {Color? color}) => Press(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(children: [
            Icon(i, size: 24, color: color ?? context.p.text),
            if (n.isNotEmpty && n != '0') Padding(padding: const EdgeInsets.only(left: 4, right: 6), child: Text(n, style: TextStyle(color: context.p.text, fontWeight: FontWeight.w600))),
          ]),
        ),
      );

  void _openFull(BuildContext context) {
    api.post('/zl/photo/use', {'photo': ph['id']}).catchError((_) => null);
    Navigator.of(context).push(fade(Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(child: InteractiveViewer(child: Hero(tag: 'ph-${ph['id']}', child: NetImg(ph['img'], fit: BoxFit.contain)))),
        SafeArea(child: Padding(padding: const EdgeInsets.all(14), child: RoundBtn(Icons.close_rounded, onImage: true, onTap: () => Navigator.pop(context)))),
        Positioned(
          left: 16,
          right: 16,
          bottom: 30,
          child: Text('Photo by ${(ph['by'] as Map)['name']} on Unsplash', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        ),
      ]),
    )));
  }

  void _comments(BuildContext context) async {
    await showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => _PhotoComments(id: ph['id']));
    try {
      final r = await api.get('/zl/photo/comments?photo=${ph['id']}');
      if (mounted) setState(() => ph['comments'] = (r['comments'] as List).length);
    } catch (_) {}
  }

  static String _cap(String s) => s.isEmpty ? 'Africa' : s[0].toUpperCase() + s.substring(1);
  static Color? _hex(String? h) => h == null || h.length != 7 ? null : Color(int.parse('FF${h.substring(1)}', radix: 16));
}

class _PhotoComments extends StatefulWidget {
  final String id;
  const _PhotoComments({required this.id});
  @override
  State<_PhotoComments> createState() => _PhotoCommentsState();
}

class _PhotoCommentsState extends State<_PhotoComments> {
  List? _c;
  final _t = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/photo/comments?photo=${widget.id}');
      if (mounted) setState(() => _c = r['comments']);
    } catch (_) {
      if (mounted) setState(() => _c = []);
    }
  }

  Future<void> _send() async {
    final t = _t.text.trim();
    if (t.isEmpty) return;
    _t.clear();
    try {
      final c = await api.post('/zl/photo/comment', {'photo': widget.id, 'text': t});
      setState(() => _c = [c, ...?_c]);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .65,
        child: Column(children: [
          Text('Comments', style: display(24, color: p.text)),
          Expanded(
            child: _c == null
                ? const Loading()
                : _c!.isEmpty
                    ? Center(child: Text('Say something about this moment 💬', style: TextStyle(color: p.sub)))
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final c in _c!)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Avatar(c['ph'], c['n'] ?? c['a'] ?? '', size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${(c['n'] as String?)?.isNotEmpty == true ? c['n'] : c['a']} · ${ago(c['at'])}', style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  Text(c['t'], style: TextStyle(color: p.text, height: 1.4)),
                                ]),
                              ),
                            ]),
                          ),
                      ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 10, 10),
              child: Row(children: [
                Expanded(child: TextField(controller: _t, decoration: const InputDecoration(hintText: 'Add a comment…'))),
                IconButton(onPressed: _send, icon: Icon(Icons.send_rounded, color: p.dark ? Colors.white : Zc.green)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Grid of the places library, with category filters.
class PlacesGrid extends StatefulWidget {
  final String q;
  const PlacesGrid({super.key, this.q = ''});
  @override
  State<PlacesGrid> createState() => _PlacesGridState();
}

class _PlacesGridState extends State<PlacesGrid> {
  String? _cat;
  @override
  Widget build(BuildContext context) {
    final list = Places.all.where((p) => p.photo && (_cat == null || p.cat == _cat) && (widget.q.isEmpty || p.name.toLowerCase().contains(widget.q) || p.country.toLowerCase().contains(widget.q))).toList();
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4), children: [
            for (final c in [null, ...Places.cats])
              Padding(padding: const EdgeInsets.only(right: 8), child: Chip2(c ?? 'All', on: _cat == c, onTap: () => setState(() => _cat = c))),
          ]),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .72),
          itemCount: list.length,
          itemBuilder: (_, i) => PlaceCard(place: list[i]),
        ),
      ),
    ]);
  }
}

/// Real posts from people who visited places.
class TravellersFeed extends StatefulWidget {
  const TravellersFeed({super.key});
  @override
  State<TravellersFeed> createState() => _TravellersFeedState();
}

class _TravellersFeedState extends State<TravellersFeed> {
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
      final r = await api.get('/feed?n=40');
      final posts = (r['posts'] as List);
      final ids = posts.map((x) => x['id']).join(',');
      final ex = ids.isEmpty ? {'extras': {}} : await api.get('/zl/post-extras?ids=${Uri.encodeComponent(ids)}');
      setState(() {
        _posts = posts;
        _who = r['who'] ?? {};
        _extras = ex['extras'] ?? {};
        _err = null;
      });
    } catch (e) {
      setState(() => _err = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Loading();
    if (_err != null) return ErrorView(_err!, _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(top: 6, bottom: 120), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Pill('Share a visit', icon: Icons.add_a_photo_rounded, onTap: () async {
            final ok = await Navigator.of(context).push(fade(const NewPostScreen()));
            if (ok == true) _load();
          }),
        ),
        if (_posts.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Text('No visits yet. Be the first to share one!', textAlign: TextAlign.center, style: TextStyle(color: context.p.sub))),
        for (final p in _posts) PostCard(post: p, who: _who, extra: _extras[p['id']]),
        if (_posts.isNotEmpty) Center(child: TextButton(onPressed: () => Shell.of(context)?.go(3), child: const Text('Ask Nuru where to go next →'))),
      ]),
    );
  }
}
