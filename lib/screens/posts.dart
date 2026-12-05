import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../core/api.dart';
import '../core/places.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'place.dart';

/// Small card on Home for a real traveller's visit.
class VisitMini extends StatelessWidget {
  final Map v;
  const VisitMini({super.key, required this.v});
  @override
  Widget build(BuildContext context) {
    final img = (v['images'] as List?)?.firstOrNull as String?;
    final place = v['place'] as Map?;
    return Press(
      onTap: () => Navigator.of(context).push(fade(PostScreen(id: v['id']))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 220,
          child: Stack(fit: StackFit.expand, children: [
            NetImg(img),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black45, Colors.transparent, Colors.black87], stops: [0, .4, 1]))),
            Positioned(
              left: 12,
              top: 12,
              right: 12,
              child: Row(children: [
                Avatar(v['ph'], v['n'] ?? v['u'] ?? '', size: 30),
                const SizedBox(width: 8),
                Expanded(child: Text(v['n'] ?? '@${v['u']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13))),
              ]),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (place != null) Text(place['name'], maxLines: 2, style: display(20, italic: true, color: Colors.white)),
                const SizedBox(height: 6),
                Row(children: [
                  const Icon(Icons.favorite_rounded, color: Colors.white, size: 15),
                  Text(' ${v['likes']}   ', style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                  const Icon(Icons.flag_rounded, color: Zc.lime, size: 15),
                  Text(' ${v['been']} been here', style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A real person's post. Visit posts (with a place) get Gift and "I've been here".
class PostCard extends StatefulWidget {
  final Map post;
  final Map who;
  final Map? extra;
  const PostCard({super.key, required this.post, required this.who, this.extra});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late Map post = Map.of(widget.post);
  late Map extra = Map.of(widget.extra ?? {'been': 0, 'beenMe': false, 'gifts': {}, 'giftPoints': 0});
  int _img = 0;

  int get _likes => (post['r'] as Map? ?? {}).values.fold<int>(0, (a, b) => a + (b as int));
  bool get _liked => post['m'] != null;

  Future<void> _like() async {
    final was = post['m'];
    setState(() {
      final r = Map<String, dynamic>.from(post['r'] ?? {});
      if (was != null) {
        r[was] = (r[was] ?? 1) - 1;
        if (r[was] <= 0) r.remove(was);
        post['m'] = null;
      } else {
        r['❤️'] = (r['❤️'] ?? 0) + 1;
        post['m'] = '❤️';
      }
      post['r'] = r;
    });
    try {
      await api.post('/posts/react', {'id': post['id'], 'emoji': was != null ? '' : '❤️'});
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _been() async {
    setState(() {
      extra['beenMe'] = !(extra['beenMe'] == true);
      extra['been'] = (extra['been'] ?? 0) + (extra['beenMe'] == true ? 1 : -1);
    });
    try {
      final r = await api.post('/zl/been', {'post': post['id']});
      setState(() {
        extra['beenMe'] = r['been'];
        extra['been'] = r['count'];
      });
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final a = widget.who[post['a']] ?? {'n': post['a'], 'u': post['a']};
    final imgs = (post['i'] as List?)?.cast<String>() ?? [];
    final place = post['p'] != null ? Places.byId[post['p']] : null;
    final mine = post['a'] == store.user?['username'];
    final gifts = (extra['gifts'] as Map?) ?? {};
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(28), border: Border.all(color: p.line)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
          child: Row(children: [
            Avatar(a['ph'], a['n'] ?? '', size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(a['n'] ?? a['u'] ?? '', style: TextStyle(fontWeight: FontWeight.w700, color: p.text), overflow: TextOverflow.ellipsis)),
                  if (a['pr'] == true) const Padding(padding: EdgeInsets.only(left: 4), child: Text('👑', style: TextStyle(fontSize: 12))),
                ]),
                if (place != null)
                  Press(
                    onTap: () => openPlace(context, place),
                    child: Row(children: [
                      Icon(Icons.place_rounded, size: 13, color: p.dark ? Zc.lime : Zc.greenText),
                      const SizedBox(width: 2),
                      Flexible(child: Text('${place.name}, ${place.country}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.dark ? Zc.lime : Zc.greenText, fontSize: 12.5, fontWeight: FontWeight.w600))),
                    ]),
                  )
                else
                  Text(ago(post['at']), style: TextStyle(color: p.sub, fontSize: 12)),
              ]),
            ),
            Text(place != null ? ago(post['at']) : '', style: TextStyle(color: p.sub, fontSize: 12)),
            const SizedBox(width: 6),
          ]),
        ),
        if (imgs.isNotEmpty)
          AspectRatio(
            aspectRatio: 4 / 5,
            child: Stack(children: [
              PageView.builder(itemCount: imgs.length, onPageChanged: (i) => setState(() => _img = i), itemBuilder: (_, i) => GestureDetector(onDoubleTap: _liked ? null : _like, child: NetImg(imgs[i]))),
              if (imgs.length > 1)
                Positioned(right: 12, top: 12, child: Glass(radius: 20, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), tint: Colors.black38, child: Text('${_img + 1}/${imgs.length}', style: const TextStyle(color: Colors.white, fontSize: 12)))),
              if (gifts.isNotEmpty)
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Glass(radius: 20, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), tint: Colors.black38, child: Text(gifts.keys.map((g) => giftEmoji(g)).take(5).join(' ') + '  ${extra['giftPoints']} pts', style: const TextStyle(color: Colors.white, fontSize: 12.5))),
                ),
            ]),
          ),
        if ((post['t'] as String?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Text(post['t'], style: TextStyle(color: p.text, height: 1.45, fontSize: 15))),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 10, 8),
          child: Row(children: [
            _act(_liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, '$_likes', _like, color: _liked ? Zc.danger : null),
            _act(Icons.mode_comment_outlined, '${(post['c'] as List?)?.length ?? 0}', () => showComments(context, post['id'])),
            _act(Icons.ios_share_rounded, '', () => SharePlus.instance.share(ShareParams(text: "${a['n'] ?? a['u']}'s visit${place != null ? ' to ${place.name}' : ''} on ZuaLingo 🌍"))),
            const Spacer(),
            if (place != null && !mine) ...[
              Press(
                onTap: _been,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: extra['beenMe'] == true ? Zc.leaf.withValues(alpha: .15) : p.card2, borderRadius: BorderRadius.circular(18)),
                  child: Text('${extra['beenMe'] == true ? '✓ ' : '🚩 '}Been here${(extra['been'] ?? 0) > 0 ? ' · ${extra['been']}' : ''}', style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 6),
              Press(
                onTap: () async {
                  final sent = await showGiftSheet(context, post['id'], a['n'] ?? a['u']);
                  if (sent != null) {
                    setState(() {
                      final g = Map<String, dynamic>.from(extra['gifts'] ?? {});
                      g[sent['id']] = (g[sent['id']] ?? 0) + 1;
                      extra['gifts'] = g;
                      extra['giftPoints'] = (extra['giftPoints'] ?? 0) + sent['points'];
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFF5B301), Color(0xFFFF8A3D)]), borderRadius: BorderRadius.circular(18)),
                  child: const Text('🎁 Gift', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _act(IconData i, String n, VoidCallback onTap, {Color? color}) => Press(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(children: [
            Icon(i, size: 23, color: color ?? context.p.text),
            if (n.isNotEmpty && n != '0') Padding(padding: const EdgeInsets.only(left: 4), child: Text(n, style: TextStyle(color: context.p.text, fontWeight: FontWeight.w600))),
          ]),
        ),
      );
}

String giftEmoji(String id) => const {'rose': '🌹', 'kola': '🌰', 'palmwine': '🥥', 'jollof': '🍛', 'drum': '🪘', 'kente': '🧣', 'baobab': '🌳', 'lion': '🦁', 'crown': '👑'}[id] ?? '🎁';

Future<Map?> showGiftSheet(BuildContext context, String postId, String toName) {
  return showModalBottomSheet<Map>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _GiftSheet(postId: postId, toName: toName),
  );
}

class _GiftSheet extends StatefulWidget {
  final String postId, toName;
  const _GiftSheet({required this.postId, required this.toName});
  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  Map? _pts;
  String? _sel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    api.get('/zl/points').then((r) => mounted ? setState(() => _pts = r) : null).catchError((_) => null);
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      await api.post('/zl/gift', {'post': widget.postId, 'gift': _sel});
      final g = (_pts!['gifts'] as List).firstWhere((x) => x['id'] == _sel);
      if (mounted) {
        Navigator.pop(context, g);
        toast(context, '${g['emoji']} ${g['name']} sent to ${widget.toName}!');
      }
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final gifts = (_pts?['gifts'] as List?) ?? [];
    final bal = _pts?['balance'] ?? 0;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Send a gift to ${widget.toName}', style: display(26, color: p.text)),
          const SizedBox(height: 4),
          Text('You have $bal points. Learn lessons and play to earn more.', style: TextStyle(color: p.sub)),
          const SizedBox(height: 16),
          if (_pts == null)
            const SizedBox(height: 180, child: Loading())
          else
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final g in gifts)
                  Press(
                    onTap: () => setState(() => _sel = g['id']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: _sel == g['id'] ? Zc.gold.withValues(alpha: .18) : p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _sel == g['id'] ? Zc.gold : p.line, width: _sel == g['id'] ? 2 : 1),
                      ),
                      child: Opacity(
                        opacity: g['points'] > bal ? .45 : 1,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          AnimatedScale(scale: _sel == g['id'] ? 1.25 : 1, duration: const Duration(milliseconds: 250), curve: Curves.elasticOut, child: Text(g['emoji'], style: const TextStyle(fontSize: 32))),
                          const SizedBox(height: 6),
                          Text(g['name'], style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 12.5)),
                          Text('${g['points']} pts', style: TextStyle(color: p.sub, fontSize: 11.5)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          Pill('Send gift', busy: _busy, onTap: _sel == null ? null : _send),
        ]),
      ),
    );
  }
}

/// Comments on a real post.
Future<void> showComments(BuildContext context, String postId) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Comments(postId: postId),
    );

class _Comments extends StatefulWidget {
  final String postId;
  const _Comments({required this.postId});
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  List _c = [];
  Map _who = {};
  bool _loading = true;
  final _t = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/post?id=${Uri.encodeComponent(widget.postId)}');
      setState(() {
        _c = r['post']['c'] ?? [];
        _who = r['who'] ?? {};
      });
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _send() async {
    final t = _t.text.trim();
    if (t.isEmpty) return;
    _t.clear();
    try {
      await api.post('/comments', {'post': widget.postId, 'text': t});
      _load();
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
        height: MediaQuery.sizeOf(context).height * .7,
        child: Column(children: [
          Text('Comments', style: display(24, color: p.text)),
          Expanded(
            child: _loading
                ? const Loading()
                : _c.isEmpty
                    ? Center(child: Text('Be the first to say something nice 💬', style: TextStyle(color: p.sub)))
                    : ListView(padding: const EdgeInsets.all(16), children: [
                        for (final c in _c)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Avatar(_who[c['a']]?['ph'], _who[c['a']]?['n'] ?? c['a'] ?? '', size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${_who[c['a']]?['n'] ?? c['a']}  · ${ago(c['at'])}', style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(c['t'] ?? (c['g'] != null ? '🎞️ GIF' : '🎙️ Voice note'), style: TextStyle(color: p.text, height: 1.4)),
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
                Expanded(child: TextField(controller: _t, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Add a comment…'))),
                IconButton(onPressed: _send, icon: Icon(Icons.send_rounded, color: p.dark ? Colors.white : Zc.green)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// One post, full screen.
class PostScreen extends StatefulWidget {
  final String id;
  const PostScreen({super.key, required this.id});
  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  Map? _r, _extra;
  Object? _err;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/post?id=${Uri.encodeComponent(widget.id)}');
      final ex = await api.get('/zl/post-extras?ids=${Uri.encodeComponent(widget.id)}');
      setState(() {
        _r = r;
        _extra = (ex['extras'] as Map?)?[widget.id];
      });
    } catch (e) {
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Visit', style: display(22, color: context.p.text))),
        body: _err != null
            ? ErrorView(_err!, _load)
            : _r == null
                ? const Loading()
                : ListView(children: [PostCard(post: _r!['post'], who: _r!['who'], extra: _extra)]),
      );
}

/// Posts from a place.
class PlacePosts extends StatefulWidget {
  final String placeId;
  const PlacePosts({super.key, required this.placeId});
  @override
  State<PlacePosts> createState() => _PlacePostsState();
}

class _PlacePostsState extends State<PlacePosts> {
  Map? _r;
  Map _extras = {};
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/feed?place=${widget.placeId}&n=10');
      final ids = (r['posts'] as List).map((x) => x['id']).join(',');
      final ex = ids.isEmpty ? {'extras': {}} : await api.get('/zl/post-extras?ids=${Uri.encodeComponent(ids)}');
      if (mounted) {
        setState(() {
          _r = r;
          _extras = ex['extras'] ?? {};
        });
      }
    } catch (_) {
      if (mounted) setState(() => _r = {'posts': [], 'who': {}});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_r == null) return const SizedBox(height: 80, child: Loading());
    final posts = _r!['posts'] as List;
    if (posts.isEmpty) return Text('No visits shared yet. Been here? Share your photos and collect gifts.', style: TextStyle(color: context.p.sub));
    return Column(children: [for (final p in posts) Transform.translate(offset: const Offset(-16, 0), child: SizedBox(width: MediaQuery.sizeOf(context).width, child: PostCard(post: p, who: _r!['who'], extra: _extras[p['id']])))]);
  }
}

/// Share a visit: photos, a few words, and the place.
class NewPostScreen extends StatefulWidget {
  final Place? place;
  const NewPostScreen({super.key, this.place});
  @override
  State<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends State<NewPostScreen> {
  final _t = TextEditingController();
  final _imgs = <XFile>[];
  late Place? _place = widget.place;
  bool _busy = false;

  Future<void> _pick() async {
    final x = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 82, limit: 10);
    setState(() => _imgs.addAll(x.take(10 - _imgs.length)));
  }

  Future<void> _post() async {
    setState(() => _busy = true);
    try {
      final urls = <String>[];
      for (final f in _imgs) {
        final b = await f.readAsBytes();
        final r = await api.post('/media', {'data': base64Encode(b), 'kind': 'image'}, const Duration(seconds: 90));
        urls.add(r['url']);
      }
      await api.post('/posts', {'text': _t.text.trim(), 'images': urls, if (_place != null) 'place': _place!.id});
      if (_place != null) {
        try {
          await api.post('/zl/been', {'place': _place!.id});
        } catch (_) {}
      }
      if (mounted) {
        Navigator.pop(context, true);
        toast(context, 'Shared! 🎉 Travellers can now send you gifts.');
      }
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choosePlace() async {
    final p = await showModalBottomSheet<Place>(context: context, isScrollControlled: true, builder: (_) => const PlacePicker());
    if (p != null) setState(() => _place = p);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: Text('Share a visit', style: display(24, color: p.text))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        SizedBox(
          height: 120,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            Press(
              onTap: _pick,
              child: Container(
                width: 110,
                decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.line)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_rounded, size: 30, color: p.text), const SizedBox(height: 6), Text('Add photos', style: TextStyle(color: p.sub, fontSize: 12.5))]),
              ),
            ),
            for (final f in _imgs)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(20), child: FutureBuilder(future: f.readAsBytes(), builder: (_, s) => s.hasData ? Image.memory(s.data!, width: 110, height: 120, fit: BoxFit.cover) : const SizedBox(width: 110))),
                  Positioned(right: 4, top: 4, child: RoundBtn(Icons.close_rounded, size: 28, onImage: true, onTap: () => setState(() => _imgs.remove(f)))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        Press(
          onTap: _choosePlace,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.line)),
            child: Row(children: [
              Icon(Icons.place_rounded, color: p.dark ? Zc.lime : Zc.green),
              const SizedBox(width: 10),
              Expanded(child: Text(_place == null ? 'Where was this? (adds Gift & Been here)' : '${_place!.name}, ${_place!.country}', style: TextStyle(color: _place == null ? p.sub : p.text, fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right_rounded, color: p.sub),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: _t, minLines: 4, maxLines: 8, maxLength: 2000, decoration: const InputDecoration(hintText: 'Tell people about it: the food, the people, the moment…')),
        const SizedBox(height: 16),
        Pill('Share', busy: _busy, onTap: _imgs.isEmpty && _t.text.trim().isEmpty ? null : _post),
      ]),
    );
  }
}

class PlacePicker extends StatefulWidget {
  const PlacePicker({super.key});
  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final list = Places.all.where((x) => _q.isEmpty || x.name.toLowerCase().contains(_q) || x.country.toLowerCase().contains(_q)).take(60).toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .8,
      child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: TextField(autofocus: true, decoration: const InputDecoration(hintText: 'Search a place or country', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _q = v.toLowerCase().trim()))),
        Expanded(
          child: ListView(children: [
            for (final x in list)
              ListTile(
                leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: NetImg(x.image, width: 46, height: 46)),
                title: Text(x.name, style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                subtitle: Text(x.country, style: TextStyle(color: p.sub)),
                onTap: () => Navigator.pop(context, x),
              ),
          ]),
        ),
      ]),
    );
  }
}
