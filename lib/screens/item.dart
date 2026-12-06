import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../ui/yt_player.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../ui/cards.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'nuru.dart';

/// One place, dish or people: picture, the story, and (for a dish) how to cook it with a video you watch right here.
class ItemScreen extends StatefulWidget {
  final String type, id;
  final Map? seed;
  const ItemScreen({super.key, required this.type, required this.id, this.seed});
  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  Map? _d;
  Object? _err;
  String? _yt;
  String? _by;

  Map get _card => (_d?['item'] ?? widget.seed ?? {}) as Map;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/item?type=${widget.type}&id=${Uri.encodeComponent(widget.id)}');
      if (mounted) setState(() => _d = r);
    } catch (e) {
      if (mounted) setState(() => _err = e);
    }
  }

  void _play(String id) {
    setState(() => _yt = id);
  }

  Future<void> _like() async {
    final c = _card;
    final was = c['liked'] == true;
    setState(() {
      c['liked'] = !was;
      c['likes'] = ((c['likes'] ?? 0) as int) + (was ? -1 : 1);
    });
    try {
      final r = await api.post('/zl/photo/like', {'photo': '${widget.type}:${widget.id}'});
      if (mounted) setState(() {
        c['liked'] = r['liked'];
        c['likes'] = r['likes'];
      });
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final c = _card;
    final story = (_d?['story'] as Map?) ?? {};
    final vids = ((_d?['videos'] as List?) ?? []).cast<Map>();
    final paras = ((story['story'] ?? '') as String).split(RegExp(r'\n\s*\n')).where((s) => s.trim().isNotEmpty).toList();
    final ph = c['photo'];
    final by = ph is Map ? (ph['by'] is Map ? ph['by']['name'] as String? : null) : null;
    final isFood = widget.type == 'food';
    return Scaffold(
      backgroundColor: p.bg,
      body: _err != null && _d == null && widget.seed == null
          ? SafeArea(child: ErrorView(_err!, _load))
          : CustomScrollView(slivers: [
              SliverToBoxAdapter(
                child: Stack(children: [
                  AspectRatio(
                    aspectRatio: 16 / 11,
                    child: _yt != null
                        ? YtPlayer(id: _yt!, aspect: 16 / 11)
                        : Stack(fit: StackFit.expand, children: [
                            _Hero(card: c, gallery: ((_d?['gallery'] as List?) ?? []).cast<Map>(), onPage: (b) => setState(() => _by = b)),
                            if (isFood && vids.isNotEmpty)
                              Center(child: Press(onTap: () => _play(vids.first['id']), child: Container(width: 72, height: 72, decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5), shape: BoxShape.circle), child: const Icon(ZI.play, color: Colors.white, size: 34)))),
                          ]),
                  ),
                  Positioned(top: MediaQuery.paddingOf(context).top + 8, left: 16, child: RoundBtn(ZI.arrow_left, onImage: true, onTap: () => Navigator.pop(context))),
                  if ((_by ?? by) != null && _yt == null) Positioned(left: 16, bottom: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)), child: Text('Photo by ${_by ?? by}', style: const TextStyle(color: Colors.white, fontSize: 11.5)))),
                ]),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(kicker(c), style: TextStyle(color: Zc.green, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(title(c), style: display(32, color: p.text)),
                    if ((c['teaser'] ?? '').toString().isNotEmpty) ...[const SizedBox(height: 8), Text(c['teaser'], style: TextStyle(color: p.sub, fontSize: 16, height: 1.4))],
                    const SizedBox(height: 16),
                    _actions(context, c),
                    const SizedBox(height: 22),
                    if (_d == null && _err == null) const Padding(padding: EdgeInsets.all(30), child: Loading()),
                    for (final s in paras) Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(s, style: TextStyle(color: p.text, fontSize: 17, height: 1.6, fontWeight: FontWeight.w500))),
                    if (((story['sections'] as List?) ?? []).isNotEmpty) _Article(sections: (story['sections'] as List).cast<Map>()),
                    if (_d != null && paras.isEmpty && _err == null) Text("We are still writing this one. Check back soon.", style: TextStyle(color: p.sub)),
                    ..._extra(context, story),
                  ]),
                ),
              ),
              if (vids.isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionTitle(isFood ? 'Watch it cooked' : 'Watch')),
                SliverToBoxAdapter(child: Rail(height: 212, children: [for (final v in vids) VideoTile(v, width: 250)])),
              ],
              if (((_d?['related'] as List?) ?? []).isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionTitle('More from ${c['country']}')),
                SliverToBoxAdapter(child: Rail(height: 196, children: [for (final r in (_d!['related'] as List).cast<Map>()) StoryCard(r, width: 210, aspect: 1.5)])),
              ],
              if (((_d?['foods'] as List?) ?? []).isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionTitle('What they eat')),
                SliverToBoxAdapter(child: Rail(height: 196, children: [for (final r in (_d!['foods'] as List).cast<Map>()) StoryCard(r, width: 210, aspect: 1.5)])),
              ],
              SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 40)),
            ]),
    );
  }

  Widget _actions(BuildContext context, Map c) {
    final p = context.p;
    Widget btn(IconData i, String t, VoidCallback f, {bool on = false}) => Expanded(
          child: Press(
            onTap: f,
            child: Container(
              height: 48,
              decoration: BoxDecoration(color: on ? (p.dark ? Zc.lime.withValues(alpha: .16) : Zc.mintWash) : p.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: on ? (p.dark ? Zc.lime : Zc.leaf) : p.line)),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, size: 19, color: on ? (p.dark ? Zc.lime : Zc.green) : p.text), const SizedBox(width: 7), Text(t, style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 14))]),
            ),
          ),
        );
    return Row(children: [
      btn(c['liked'] == true ? ZI.heart_fill : ZI.heart, '${c['likes'] ?? 0}', _like, on: c['liked'] == true),
      const SizedBox(width: 8),
      btn(ZI.comment, '${c['comments'] ?? 0}', () async {
        await showSubjectComments(context, '${widget.type}:${widget.id}');
        try {
          final r = await api.get('/zl/photo/comments?photo=${widget.type}:${Uri.encodeComponent(widget.id)}');
          if (mounted) setState(() => c['comments'] = (r['comments'] as List).length);
        } catch (_) {}
      }),
      const SizedBox(width: 8),
      btn(ZI.share, 'Share', () => Share.share('${title(c)}: ${c['teaser'] ?? ''}\nRead the full story on ZuaLingo.')),
    ]);
  }

  List<Widget> _extra(BuildContext context, Map s) {
    final p = context.p;
    final out = <Widget>[];
    Widget head(String t) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 10), child: Text(t, style: display(21, color: p.text)));
    Widget bullet(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 8, right: 10), child: Container(width: 6, height: 6, decoration: BoxDecoration(color: p.dark ? Zc.lime : Zc.leaf, shape: BoxShape.circle))), Expanded(child: Text(t, style: TextStyle(color: p.text, fontSize: 15.5, height: 1.5)))]));
    List<String> list(String k) => ((s[k] as List?) ?? []).map((e) => e.toString()).toList();
    final facts = list('facts');
    if (facts.isNotEmpty) {
      out.add(head('Good to know'));
      out.addAll(facts.map(bullet));
    }
    for (final e in [('where', 'Where you will find it'), ('bestTime', 'Best time to go'), ('people', 'The people'), ('languages', 'Language'), ('greeting', 'A greeting')]) {
      final v = (s[e.$1] ?? '').toString();
      if (v.isNotEmpty) out.add(Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.$2.toUpperCase(), style: TextStyle(color: p.sub, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1)), const SizedBox(height: 4), Text(v, style: TextStyle(color: p.text, fontSize: 16, height: 1.45))])));
    }
    final ing = list('ingredients');
    if (ing.isNotEmpty) {
      out.add(head('What you need'));
      out.addAll(ing.map(bullet));
    }
    final steps = list('steps');
    if (steps.isNotEmpty) {
      out.add(head('How to cook it'));
      for (var i = 0; i < steps.length; i++) {
        out.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 28, height: 28, alignment: Alignment.center, decoration: BoxDecoration(color: p.dark ? Zc.lime.withValues(alpha: .16) : Zc.mint, shape: BoxShape.circle), child: Text('${i + 1}', style: TextStyle(color: p.dark ? Zc.lime : Zc.green, fontWeight: FontWeight.w700, fontSize: 13))),
            const SizedBox(width: 12),
            Expanded(child: Text(steps[i], style: TextStyle(color: p.text, fontSize: 15.5, height: 1.5))),
          ]),
        ));
      }
    }
    final tips = list('tips');
    if (tips.isNotEmpty) {
      out.add(head('Cook\'s tips'));
      out.addAll(tips.map(bullet));
    }
    final known = list('known');
    if (known.isNotEmpty) {
      out.add(head('Known for'));
      out.addAll(known.map(bullet));
    }
    if (widget.type == 'place') {
      out.add(const SizedBox(height: 18));
      out.add(Pill('Plan a trip with Nuru', icon: ZI.flight, onTap: () => Navigator.of(context).push(fade(NuruScreen(standalone: true, travel: 'flight', place: title(_card), opening: "I'd love to visit ${title(_card)} in ${_card['country']}!")))));
    }
    return out;
  }
}

/// A video, played inside ZuaLingo, with comments and more like it.
class VideoScreen extends StatefulWidget {
  final String id;
  final Map? seed;
  const VideoScreen({super.key, required this.id, this.seed});
  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  Map? _d;
  Map get _v => (_d?['video'] ?? widget.seed ?? {}) as Map;

  @override
  void initState() {
    super.initState();
    api.get('/zl/video?id=${widget.id}').then((r) => mounted ? setState(() => _d = r) : null).catchError((_) => null);
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _like() async {
    final c = _v;
    final was = c['liked'] == true;
    setState(() {
      c['liked'] = !was;
      c['likes'] = ((c['likes'] ?? 0) as int) + (was ? -1 : 1);
    });
    try {
      final r = await api.post('/zl/photo/like', {'photo': 'video:${widget.id}'});
      if (mounted) setState(() {
        c['liked'] = r['liked'];
        c['likes'] = r['likes'];
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final v = _v;
    final rel = ((_d?['related'] as List?) ?? []).cast<Map>();
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(children: [
          Stack(children: [
            YtPlayer(id: widget.id),
            Positioned(top: 8, left: 8, child: RoundBtn(ZI.arrow_left, onImage: true, size: 38, onTap: () => Navigator.pop(context))),
          ]),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 30), children: [
              Text(v['title'] ?? '', style: display(21, color: p.text)),
              const SizedBox(height: 6),
              Text('${v['channel'] ?? ''} · ${views((v['views'] ?? 0) as num)} views', style: TextStyle(color: p.sub)),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Press(onTap: _like, child: _chip(context, v['liked'] == true ? ZI.heart_fill : ZI.heart, '${v['likes'] ?? 0}', v['liked'] == true))),
                const SizedBox(width: 8),
                Expanded(child: Press(onTap: () => showSubjectComments(context, 'video:${widget.id}'), child: _chip(context, ZI.comment, '${v['comments'] ?? 0}', false))),
                const SizedBox(width: 8),
                Expanded(child: Press(onTap: () => Share.share('${v['title']} on ZuaLingo'), child: _chip(context, ZI.share, 'Share', false))),
              ]),
              if (rel.isNotEmpty) ...[
                const SizedBox(height: 26),
                Text('More like this', style: display(20, color: p.text)),
                const SizedBox(height: 14),
                for (final r in rel) Padding(padding: const EdgeInsets.only(bottom: 18), child: VideoTile(r)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _chip(BuildContext context, IconData i, String t, bool on) {
    final p = context.p;
    return Container(
      height: 46,
      decoration: BoxDecoration(color: on ? (p.dark ? Zc.lime.withValues(alpha: .16) : Zc.mintWash) : p.card, borderRadius: BorderRadius.circular(23), border: Border.all(color: on ? (p.dark ? Zc.lime : Zc.leaf) : p.line)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, size: 18, color: on ? (p.dark ? Zc.lime : Zc.green) : p.text), const SizedBox(width: 7), Text(t, style: TextStyle(color: p.text, fontWeight: FontWeight.w600))]),
    );
  }
}

Future<void> showSubjectComments(BuildContext context, String subject) => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => _Comments(subject: subject));

class _Comments extends StatefulWidget {
  final String subject;
  const _Comments({required this.subject});
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  List? _c;
  final _t = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/photo/comments?photo=${Uri.encodeComponent(widget.subject)}');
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
      final c = await api.post('/zl/photo/comment', {'photo': widget.subject, 'text': t});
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
        height: MediaQuery.sizeOf(context).height * .66,
        child: Column(children: [
          Text('Comments', style: display(22, color: p.text)),
          const SizedBox(height: 6),
          Expanded(
            child: _c == null
                ? const Loading()
                : _c!.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(30), child: Text('Be the first to say something. Did you cook this? Been here? Tell people.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4))))
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final c in _c!)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Avatar(c['ph'], c['n'] ?? c['a'] ?? '', size: 34),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${(c['n'] as String?)?.isNotEmpty == true ? c['n'] : c['a']} · ${ago(c['at'])}', style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                Text(c['t'], style: TextStyle(color: p.text, height: 1.4)),
                              ])),
                            ]),
                          ),
                      ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 10, 10),
              child: Row(children: [
                Expanded(child: TextField(controller: _t, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Add a comment'))),
                IconButton(onPressed: _send, icon: Icon(ZI.arrow_up, color: p.dark ? Colors.white : Zc.green)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Photo pager for the top of a story: the cover photo first, then the gallery. No tint over the pictures.
class _Hero extends StatefulWidget {
  final Map card;
  final List<Map> gallery;
  final ValueChanged<String?> onPage;
  const _Hero({required this.card, required this.gallery, required this.onPage});
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  int _i = 0;
  @override
  Widget build(BuildContext context) {
    final g = widget.gallery;
    if (g.isEmpty) return SmartImg(widget.card);
    return Stack(fit: StackFit.expand, children: [
      PageView.builder(
        itemCount: g.length,
        onPageChanged: (i) {
          setState(() => _i = i);
          widget.onPage(g[i]['by']?.toString());
        },
        itemBuilder: (_, i) => CachedNetworkImage(imageUrl: (g[i]['img'] ?? g[i]['thumb']).toString(), fit: BoxFit.cover, fadeInDuration: const Duration(milliseconds: 250), placeholder: (_, __) => const ColoredBox(color: Color(0xFFEFEFEF)), errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFEFEFEF))),
      ),
      if (g.length > 1)
        Positioned(
          bottom: 14,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(12)),
            child: Text('${_i + 1} / ${g.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ),
    ]);
  }
}

/// The long write-up: titled sections, the first two open, the rest behind a clear Read more button.
class _Article extends StatefulWidget {
  final List<Map> sections;
  const _Article({required this.sections});
  @override
  State<_Article> createState() => _ArticleState();
}

class _ArticleState extends State<_Article> {
  bool _all = false;
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final shown = _all ? widget.sections : widget.sections.take(2).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final s in shown) ...[
        const SizedBox(height: 14),
        Text((s['title'] ?? '').toString(), style: display(22, color: p.text)),
        const SizedBox(height: 10),
        for (final para in (s['body'] ?? '').toString().split(RegExp(r'\n\s*\n')).where((x) => x.trim().isNotEmpty))
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(para.trim(), style: TextStyle(color: p.text, fontSize: 16.5, height: 1.62))),
      ],
      if (widget.sections.length > 2)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Press(
            onTap: () => setState(() => _all = !_all),
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(25)),
              child: Text(_all ? 'Show less' : 'Read more (${widget.sections.length - 2} more sections)', style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
    ]);
  }
}
