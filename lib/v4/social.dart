import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'icons.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';
import 'zuba.dart';

// ---------------------------------------------------------------- data

class Person {
  final String id, name, photo, from, bio;
  final bool verified;
  final int followers, following;
  const Person(this.id, this.name, this.photo, this.from, this.bio, {this.verified = false, this.followers = 1200, this.following = 310});
}

class Post {
  final String id, user, location, caption, ago;
  final List<String> photos;
  final String? phrase, meaning, duration;
  final String? source; // set for posts imported from another platform (e.g. Instagram); those can't receive gifts
  int likes, comments, gifts;
  Post(this.id, this.user, this.photos, this.location, this.caption, this.ago, {this.likes = 0, this.comments = 0, this.gifts = 0, this.phrase, this.meaning, this.duration, this.source});
  bool get video => duration != null;
  bool get giftable => source == null;
}

const people = {
  'kofi.walks': Person('kofi.walks', 'Kofi Mensah', 'm_phone.jpg', 'Accra, Ghana', 'Walking every wonder on this continent. 31 countries and counting.', verified: true, followers: 48200, following: 512),
  'thandi.sa': Person('thandi.sa', 'Thandi Nkosi', 'attire2.jpg', 'Durban, South Africa', 'isiZulu teacher · I post the words behind the places 🇿🇦', verified: true, followers: 21900),
  'zainab.eats': Person('zainab.eats', 'Zainab Bello', 'streetfood.jpg', 'Kano, Nigeria', 'Street food is history you can eat.', followers: 9400),
  'amina.k': Person('amina.k', 'Amina Kariuki', 'beachattire.jpg', 'Mombasa, Kenya', 'Coast girl. Swahili poetry & sunsets.', followers: 15300),
  'lagos.girls': Person('lagos.girls', 'The Lagos Girls', 'selfie4.jpg', 'Lagos, Nigeria', 'Four friends, one city, endless plans.', followers: 30100),
  'nia.cooks': Person('nia.cooks', 'Nia Adeyemi', 'cook1.jpg', 'Ibadan, Nigeria', 'Cooking my grandmother’s recipes, one video at a time.', verified: true, followers: 67800),
  'tunde.trips': Person('tunde.trips', 'Tunde Akin', 'turban.jpg', 'Abuja, Nigeria', 'Desert lover. Photographer. Learning Arabic & Hausa.', followers: 7300),
  'leila.cairo': Person('leila.cairo', 'Leila Hassan', 'citadel.jpg', 'Cairo, Egypt', 'Show me your city, I’ll show you mine.', followers: 12600),
};

final posts = <Post>[
  Post('p1', 'kofi.walks', ['sphinx.jpg', 'pyramids.jpg', 'turban.jpg'], 'Pyramids of Giza, Egypt', 'Stood in front of 4,500 years of history and felt very, very small. The guide taught me “Shukran” and I have said it 200 times since.', '2h', likes: 12840, comments: 412, phrase: 'Shukran', meaning: 'Thank you · Arabic', source: 'Instagram'),
  Post('p2', 'thandi.sa', ['capetown.jpg'], 'Table Mountain, Cape Town', 'When the cloud “tablecloth” rolls over the mountain, the old people say the devil is smoking his pipe again. Sawubona from the top!', '5h', likes: 8710, comments: 230, phrase: 'Sawubona', meaning: 'I see you · hello in isiZulu', source: 'Instagram'),
  Post('p3', 'nia.cooks', ['rice.jpg', 'plantain.jpg'], 'Ibadan, Nigeria', 'Sunday jollof, the way Mama made it: patience first, then pepper. Full class is up in Explore → Cook.', '8h', likes: 22300, comments: 1104, gifts: 340, phrase: 'Ó dùn gan-an!', meaning: 'It’s really delicious · Yorùbá', duration: '0:48'),
  Post('p4', 'amina.k', ['zanzi_sunset.jpg', 'zanzibar.jpg'], 'Stone Town, Zanzibar', 'Pole pole. Slowly, slowly. The island teaches you to stop rushing the sunset.', '1d', likes: 15400, comments: 389, gifts: 120, phrase: 'Pole pole', meaning: 'Slowly, slowly · Swahili'),
  Post('p5', 'lagos.girls', ['selfie4.jpg'], 'Freedom Park, Lagos', 'Lunch break turned into a whole photoshoot. Lagos, we love you even in traffic 💚', '1d', likes: 6020, comments: 140, gifts: 22),
  Post('p6', 'leila.cairo', ['citadel.jpg'], 'Citadel of Saladin, Cairo', 'The whole city below me, a thousand minarets and one very happy girl.', '2d', likes: 9800, comments: 201, phrase: 'Ahlan wa sahlan', meaning: 'Welcome · Arabic', source: 'Instagram'),
];

Person personOf(String id) => people[id] ?? Person(id, app.name, 'avatar.jpg', app.country, app.bio);

// ---------------------------------------------------------------- follow button

class FollowBtn extends StatelessWidget {
  final String user;
  final bool small;
  const FollowBtn(this.user, {super.key, this.small = true});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final on = app.following.contains(user);
          return Tap(
            onTap: () => app.toggleFollow(user),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: small ? 32 : 42,
              padding: EdgeInsets.symmetric(horizontal: small ? 14 : 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Colors.white : Z.forest,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: on ? Z.border : Z.forest, width: 1.3),
              ),
              child: Text(on ? 'Following' : 'Follow', style: t(small ? 12.5 : 14, w: FontWeight.w700, c: on ? Z.ink : Colors.white)),
            ),
          );
        },
      );
}

String compact(int n) => n >= 1000000 ? '${(n / 1000000).toStringAsFixed(1)}M' : n >= 10000 ? '${(n / 1000).toStringAsFixed(0)}k' : n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

// ---------------------------------------------------------------- stories

class StoriesRow extends StatelessWidget {
  const StoriesRow({super.key});
  @override
  Widget build(BuildContext context) {
    final ids = people.keys.toList();
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _story(context, null, 'Your moment', () => go(context, const CreatePost())),
          for (final id in ids) _story(context, id, people[id]!.name.split(' ').first, () => go(context, StoryView(id))),
        ],
      ),
    );
  }

  Widget _story(BuildContext context, String? id, String label, VoidCallback onTap) => Tap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              id == null ? const Padding(padding: EdgeInsets.all(4.2), child: MeAvatar(size: 58)) : PicAvatar(people[id]!.photo, size: 58, ring: true),
              if (id == null)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(width: 22, height: 22, decoration: BoxDecoration(color: Z.forest, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), alignment: Alignment.center, child: const ZIcon('plus', size: 12, color: Colors.white, stroke: 3)),
                ),
            ]),
            const SizedBox(height: 6),
            SizedBox(width: 70, child: Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(11.5, w: FontWeight.w500, c: Z.slate))),
          ]),
        ),
      );
}

class StoryView extends StatefulWidget {
  final String user;
  const StoryView(this.user, {super.key});
  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(seconds: 6))..forward().whenComplete(() => mounted ? Navigator.maybePop(context) : null);
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = people[widget.user]!;
    final post = posts.firstWhere((x) => x.user == widget.user, orElse: () => posts.first);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/photos/${post.photos.first}', fit: BoxFit.cover),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Color(0x00000000), Color(0x00000000), Color(0xB3000000)], stops: [0, .2, .65, 1]))),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: AnimatedBuilder(animation: _a, builder: (_, __) => Bar(_a.value, fg: Colors.white, bg: Colors.white24, h: 3)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(children: [
                PicAvatar(p.photo, size: 36),
                const SizedBox(width: 10),
                Text(p.name, style: t(14, w: FontWeight.w700, c: Colors.white)),
                const SizedBox(width: 6),
                Text(post.ago, style: t(12.5, c: Colors.white70)),
                const Spacer(),
                IconButton(onPressed: () => Navigator.pop(context), icon: const ZIcon('close', size: 24, color: Colors.white)),
              ]),
            ),
            const Spacer(),
            if (post.phrase != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: Z.r20),
                child: Column(children: [
                  Text(post.phrase!, style: t(22, w: FontWeight.w800, c: Z.forest)),
                  Text(post.meaning!, style: t(12.5, c: Z.slate)),
                ]),
              ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(children: [
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white54)),
                    child: Text('Reply to ${p.name.split(' ').first}…', style: t(14, c: Colors.white70)),
                  ),
                ),
                const SizedBox(width: 10),
                if (post.giftable) ...[Tap(onTap: () => openGifts(context, post), child: const ZIcon('gift', size: 28, color: Colors.white)), const SizedBox(width: 14)],
                const ZIcon('heart', size: 28, color: Colors.white),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- post card

class PostCard extends StatefulWidget {
  final Post post;
  const PostCard(this.post, {super.key});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  int _page = 0;
  bool _burst = false, _more = false;

  void _like({bool force = false}) {
    final p = widget.post;
    if (force && app.liked.contains(p.id)) {
      setState(() => _burst = true);
    } else {
      final was = app.liked.contains(p.id);
      app.toggleLike(p.id);
      p.likes += was ? -1 : 1;
      if (!was) setState(() => _burst = true);
    }
    Timer(const Duration(milliseconds: 700), () => mounted ? setState(() => _burst = false) : null);
    if (force && !app.liked.contains(p.id)) {
      app.toggleLike(p.id);
      p.likes++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final u = personOf(p.user);
    final mine = p.user == app.username;
    return ListenableBuilder(
      listenable: app,
      builder: (_, __) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 10),
            child: Row(children: [
              Tap(onTap: mine ? null : () => go(context, PersonScreen(p.user)), child: mine ? const MeAvatar(size: 40) : PicAvatar(u.photo, size: 40, ring: true)),
              const SizedBox(width: 10),
              Expanded(
                child: Tap(
                  onTap: mine ? null : () => go(context, PersonScreen(p.user)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(mine ? app.name : u.name, overflow: TextOverflow.ellipsis, style: t(14.5, w: FontWeight.w700))),
                      if (u.verified) ...[const SizedBox(width: 4), const ZIcon('verified', size: 15, color: Z.leaf)],
                    ]),
                    const SizedBox(height: 2),
                    Row(children: [
                      const ZIcon('pin', size: 12, color: Z.leaf, stroke: 2),
                      const SizedBox(width: 3),
                      Flexible(child: Text(p.location, overflow: TextOverflow.ellipsis, style: t(12, c: Z.leaf, w: FontWeight.w600))),
                    ]),
                  ]),
                ),
              ),
              if (p.source != null) Tag('via ${p.source}', bg: Z.bg, fg: Z.slate) else if (!mine) FollowBtn(p.user),
              IconButton(onPressed: () => _menu(context), icon: const ZIcon('dots', size: 20, color: Z.slate)),
            ]),
          ),
          // media
          GestureDetector(
            onDoubleTap: () => _like(force: true),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: AspectRatio(
                aspectRatio: 4 / 4.6,
                child: ClipRRect(
                  borderRadius: Z.r20,
                  child: Stack(fit: StackFit.expand, children: [
                    PageView(
                      onPageChanged: (i) => setState(() => _page = i),
                      children: [for (final ph in p.photos) _media(ph)],
                    ),
                    if (p.photos.length > 1)
                      Positioned(right: 12, top: 12, child: Tag('${_page + 1}/${p.photos.length}', bg: Colors.black45, fg: Colors.white)),
                    if (p.video) ...[
                      Center(
                        child: Container(width: 62, height: 62, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 26, color: Z.forest)),
                      ),
                      Positioned(left: 12, top: 12, child: Tag(p.duration!, bg: Colors.black45, fg: Colors.white, icon: 'video')),
                    ],
                    if (p.phrase != null)
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          padding: const EdgeInsets.fromLTRB(10, 7, 12, 8),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .93), borderRadius: Z.r16),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 26, height: 26, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('wave', size: 14, color: Z.forest, stroke: 2.2)),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Text(p.phrase!, style: t(13.5, w: FontWeight.w800, c: Z.forest)),
                                Text(p.meaning!, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(10.5, c: Z.slate)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    IgnorePointer(
                      child: Center(
                        child: AnimatedScale(
                          scale: _burst ? 1 : 0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.elasticOut,
                          child: const ZIcon('heart.f', size: 96, color: Colors.white),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          if (p.photos.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var k = 0; k < p.photos.length; k++)
                  AnimatedContainer(duration: const Duration(milliseconds: 200), width: k == _page ? 16 : 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 2.5), decoration: BoxDecoration(color: k == _page ? Z.forest : Z.border, borderRadius: BorderRadius.circular(6))),
              ]),
            ),
          // actions
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 0),
            child: Row(children: [
              _act(app.liked.contains(p.id) ? 'heart.f' : 'heart', compact(p.likes), () => _like(), color: app.liked.contains(p.id) ? Z.coral : Z.ink),
              _act('comment', compact(p.comments), () => openComments(context, p)),
              if (p.giftable) _act('gift', compact(p.gifts), () => openGifts(context, p).then((_) => setState(() {})), color: const Color(0xFFD38A00)),
              _act('share', '', () => toast(context, 'Link copied. Share the moment 💚')),
              const Spacer(),
              Tap(onTap: () => app.toggleSave(p.id), child: ZIcon(app.saved.contains(p.id) ? 'bookmark.f' : 'bookmark', size: 23, color: app.saved.contains(p.id) ? Z.forest : Z.ink)),
            ]),
          ),
          // caption
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: GestureDetector(
              onTap: () => setState(() => _more = !_more),
              child: RichText(
                maxLines: _more ? null : 2,
                overflow: _more ? TextOverflow.visible : TextOverflow.ellipsis,
                text: TextSpan(style: t(13.5, w: FontWeight.w400, c: Z.ink, h: 1.45), children: [
                  TextSpan(text: '${mine ? app.username : u.id}  ', style: t(13.5, w: FontWeight.w700)),
                  TextSpan(text: p.caption),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Row(children: [
              Tap(onTap: () => openComments(context, p), child: Text('View all ${p.comments} comments', style: t(12.5, c: Z.muted))),
              const Spacer(),
              Text(p.ago, style: t(12, c: Z.muted)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _media(String ph) => (ph.startsWith('/') && !kIsWeb) ? Image.file(File(ph), fit: BoxFit.cover) : Image.asset('assets/photos/$ph', fit: BoxFit.cover);

  Widget _act(String icon, String n, VoidCallback onTap, {Color color = Z.ink}) => Tap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(children: [
            ZIcon(icon, size: 23, color: color),
            if (n.isNotEmpty) ...[const SizedBox(width: 5), Text(n, style: t(13, w: FontWeight.w600))],
          ]),
        ),
      );

  void _menu(BuildContext context) => sheet(
        context,
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SetRow('bookmark', 'Save moment', onTap: () => Navigator.pop(context)),
            SetRow('share', 'Share to…', onTap: () => Navigator.pop(context)),
            SetRow('people', 'About this account', onTap: () => Navigator.pop(context)),
            SetRow('eye', 'Not interested', onTap: () => Navigator.pop(context)),
            SetRow('help', 'Report', danger: true, onTap: () => Navigator.pop(context)),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- gifts

const gifts = [
  ('🌺', 'Hibiscus', 5),
  ('☕', 'Chai', 10),
  ('🥁', 'Djembe', 50),
  ('🧣', 'Kente', 100),
  ('🦁', 'Lion', 250),
  ('🌳', 'Baobab', 500),
  ('🐘', 'Elephant', 1000),
  ('👑', 'Crown', 2500),
];

Future<void> openGifts(BuildContext context, Post post) => sheet(context, _GiftSheet(post));

class _GiftSheet extends StatefulWidget {
  final Post post;
  const _GiftSheet(this.post);
  @override
  State<_GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<_GiftSheet> {
  int _g = 2, _qty = 1;
  @override
  Widget build(BuildContext context) {
    final u = personOf(widget.post.user);
    final cost = gifts[_g].$3 * _qty;
    final enough = cost <= app.zuba;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          PicAvatar(u.photo, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Send ${u.name.split(' ').first} a gift', style: t(17, w: FontWeight.w800)),
              Text('For this moment at ${widget.post.location.split(',').first}', style: t(12.5, c: Z.muted)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: Z.mintSoft, borderRadius: Z.r16),
          child: Row(children: [
            const ZIcon('spark', size: 18, color: Z.forest),
            const SizedBox(width: 8),
            Text('Your balance', style: t(13, c: Z.slate)),
            const Spacer(),
            Text('${app.zuba} ZUBA', style: t(14, w: FontWeight.w800, c: Z.forest)),
            const SizedBox(width: 10),
            Tap(onTap: () => openBuyZuba(context).then((_) => setState(() {})), child: Text('Buy', style: t(13, w: FontWeight.w800, c: Z.leaf))),
          ]),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .82,
          children: [
            for (var i = 0; i < gifts.length; i++)
              Tap(
                onTap: () => setState(() => _g = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: i == _g ? Z.mintSoft : Colors.white,
                    borderRadius: Z.r16,
                    border: Border.all(color: i == _g ? Z.forest : Z.border, width: i == _g ? 1.8 : 1),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedScale(scale: i == _g ? 1.18 : 1, duration: const Duration(milliseconds: 200), child: Text(gifts[i].$1, style: const TextStyle(fontSize: 30))),
                    const SizedBox(height: 6),
                    Text(gifts[i].$2, style: t(12, w: FontWeight.w700)),
                    Text('${gifts[i].$3}', style: t(11, c: Z.leaf, w: FontWeight.w700)),
                  ]),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(children: [
          Text('Quantity', style: t(14, w: FontWeight.w600)),
          const Spacer(),
          for (final q in [1, 5, 10])
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ZChip('×$q', on: _qty == q, onTap: () => setState(() => _qty = q)),
            ),
        ]),
        const SizedBox(height: 18),
        ZButton(
          enough ? 'Send ${gifts[_g].$2} · $cost ZUBA' : 'Get more ZUBA',
          onTap: enough
              ? () {
                  app.set(() => app.zuba -= cost);
                  widget.post.gifts += _qty;
                  Navigator.pop(context);
                  toast(context, '${gifts[_g].$1}  ${gifts[_g].$2} sent to ${u.name.split(' ').first}', icon: 'gift');
                }
              : () => openBuyZuba(context).then((_) => setState(() {})),
        ),
        const SizedBox(height: 8),
        Center(child: Text('Creators keep 80% of every gift as ZUBA points.', style: t(11.5, c: Z.muted))),
      ]),
    );
  }
}

// ---------------------------------------------------------------- comments

Future<void> openComments(BuildContext context, Post post) => sheet(context, _Comments(post));

class _Comments extends StatefulWidget {
  final Post post;
  const _Comments(this.post);
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  final _c = TextEditingController();
  final _list = <(String, String, String)>[
    ('thandi.sa', 'This is on my list for next year! Did you need a guide?', '1h'),
    ('zainab.eats', 'The light in the second photo 😍', '1h'),
    ('amina.k', 'Karibu tena! Come back to the coast after this.', '45m'),
    ('tunde.trips', 'Go at sunrise next time, almost nobody there.', '20m'),
  ];
  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.of(context).size.height * .7,
        child: Column(children: [
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('Comments', style: t(16, w: FontWeight.w800))),
          const Divider(height: 1, color: Z.border),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), children: [
              for (final c in _list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    c.$1 == app.username ? const MeAvatar(size: 36) : PicAvatar(personOf(c.$1).photo, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [Text(c.$1, style: t(13, w: FontWeight.w700)), const SizedBox(width: 6), Text(c.$3, style: t(11.5, c: Z.muted))]),
                        const SizedBox(height: 3),
                        Text(c.$2, style: t(13.5, w: FontWeight.w400, h: 1.4)),
                        const SizedBox(height: 4),
                        Text('Reply', style: t(12, w: FontWeight.w600, c: Z.muted)),
                      ]),
                    ),
                    const ZIcon('heart', size: 16, color: Z.muted),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(children: [for (final e in ['💚', '🔥', '😍', '👏', '🙌', '😂']) Expanded(child: GestureDetector(onTap: () => _c.text += e, child: Center(child: Text(e, style: const TextStyle(fontSize: 24)))))]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Row(children: [
              const MeAvatar(size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: Z.bg, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border)),
                  child: TextField(controller: _c, style: t(14), decoration: InputDecoration(border: InputBorder.none, hintText: 'Say something kind…', hintStyle: t(14, c: Z.muted))),
                ),
              ),
              const SizedBox(width: 8),
              Tap(
                onTap: () {
                  if (_c.text.trim().isEmpty) return;
                  setState(() => _list.add((app.username, _c.text.trim(), 'now')));
                  widget.post.comments++;
                  _c.clear();
                },
                child: Container(width: 44, height: 44, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('send', size: 19, color: Colors.white)),
              ),
            ]),
          ),
        ]),
      );
}

// ---------------------------------------------------------------- create post

const placeSuggestions = [
  ('Pyramids of Giza', 'Giza, Egypt'),
  ('Stone Town', 'Zanzibar, Tanzania'),
  ('Table Mountain', 'Cape Town, South Africa'),
  ('Victoria Falls', 'Zambia · Zimbabwe'),
  ('Lalibela Churches', 'Amhara, Ethiopia'),
  ('Cape Coast Castle', 'Central Region, Ghana'),
  ('Zuma Rock', 'Niger State, Nigeria'),
  ('Lekki Conservation Centre', 'Lagos, Nigeria'),
  ('Jemaa el-Fnaa', 'Marrakech, Morocco'),
  ('Maasai Mara', 'Narok, Kenya'),
];

class CreatePost extends StatefulWidget {
  const CreatePost({super.key});
  @override
  State<CreatePost> createState() => _CreatePostState();
}

class _CreatePostState extends State<CreatePost> {
  final _photos = <String>[];
  String _caption = '';
  (String, String)? _place;
  String? _phrase, _meaning;
  bool _gifts = true;
  String _who = 'Everyone';

  Future<void> _pick() async {
    if (kIsWeb) {
      setState(() => _photos.add(['zanzibar.jpg', 'capetown.jpg', 'amboseli.jpg'][_photos.length % 3]));
      return;
    }
    try {
      final files = await ImagePicker().pickMultiImage(imageQuality: 85);
      if (files.isNotEmpty) setState(() => _photos.addAll(files.map((f) => f.path)));
    } catch (_) {}
  }

  Widget _img(String p, {BoxFit fit = BoxFit.cover}) => (p.startsWith('/') && !kIsWeb) ? Image.file(File(p), fit: fit) : Image.asset('assets/photos/$p', fit: fit);

  void _share() {
    final post = Post('me${DateTime.now().millisecondsSinceEpoch}', app.username, List.of(_photos), _place == null ? app.country : '${_place!.$1}, ${_place!.$2}', _caption.isEmpty ? 'A moment worth remembering.' : _caption, 'now', phrase: _phrase, meaning: _meaning);
    posts.insert(0, post);
    app.set(() => app.myPosts.insert(0, {'photo': _photos.first, 'place': post.location}));
    Navigator.pop(context);
    toast(context, 'Your moment is live 🌍');
  }

  @override
  Widget build(BuildContext context) {
    final ready = _photos.isNotEmpty;
    return Scaffold(
      backgroundColor: Z.bg,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const ZIcon('close', size: 24)),
              Expanded(child: Text('New moment', textAlign: TextAlign.center, style: t(17, w: FontWeight.w800))),
              Tap(
                onTap: ready ? _share : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(color: ready ? Z.forest : Z.mint, borderRadius: BorderRadius.circular(30)),
                  child: Text('Share', style: t(14, w: FontWeight.w700, c: Colors.white)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
              Tap(
                onTap: _photos.isEmpty ? _pick : null,
                child: AspectRatio(
                  aspectRatio: 4 / 4.2,
                  child: Container(
                    decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border, width: 1.4)),
                    clipBehavior: Clip.antiAlias,
                    child: _photos.isEmpty
                        ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(width: 70, height: 70, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('camera', size: 32, color: Z.forest)),
                            const SizedBox(height: 14),
                            Text('Where are you right now?', style: t(17, w: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('Add photos or a video of the place', style: t(13, c: Z.muted)),
                            const SizedBox(height: 16),
                            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              ZChip('Gallery', icon: 'image', on: true, onTap: _pick),
                              const SizedBox(width: 8),
                              ZChip('Camera', icon: 'camera', onTap: _pick),
                              const SizedBox(width: 8),
                              ZChip('Video', icon: 'video', onTap: _pick),
                            ]),
                          ])
                        : _img(_photos.last),
                  ),
                ),
              ),
              if (_photos.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 64,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final p in _photos) Padding(padding: const EdgeInsets.only(right: 8), child: ClipRRect(borderRadius: Z.r12, child: SizedBox(width: 64, height: 64, child: _img(p)))),
                    Tap(onTap: _pick, child: Container(width: 64, height: 64, decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r12, border: Border.all(color: Z.border)), alignment: Alignment.center, child: const ZIcon('plus', size: 22, color: Z.forest, stroke: 2.2))),
                  ]),
                ),
              ],
              const SizedBox(height: 18),
              ZField('Your story', 'What did this place make you feel?', lines: 4, onChanged: (v) => _caption = v),
              const SizedBox(height: 18),
              Group(children: [
                SetRow('pin', 'Tag location', value: _place?.$1 ?? 'Add', onTap: _pickPlace),
                SetRow('wave', 'A word you learned here', value: _phrase ?? 'Add', onTap: _pickPhrase),
                SetRow('people', 'Tag people', value: 'Add', onTap: () {}),
                SetRow('globe', 'Who can see this', value: _who, onTap: () => setState(() => _who = _who == 'Everyone' ? 'Followers' : 'Everyone')),
                SetRow('gift', 'Allow gifts', on: _gifts, onToggle: (v) => setState(() => _gifts = v)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  void _pickPlace() => sheet(
        context,
        SizedBox(
          height: MediaQuery.of(context).size.height * .7,
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: Text('Tag a place', style: t(17, w: FontWeight.w800))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SearchBox('Search places in Africa', filter: false)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(8, 0, 8, 16), children: [
                for (final p in placeSuggestions)
                  SetRow('pin', p.$1, sub: p.$2, onTap: () {
                    setState(() => _place = p);
                    Navigator.pop(context);
                  }),
              ]),
            ),
          ]),
        ),
      );

  void _pickPhrase() {
    String a = '', b = '';
    sheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('A word you learned here', style: t(17, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Followers learn it with you. It shows on your photo.', style: t(13, c: Z.muted)),
          const SizedBox(height: 16),
          ZField('Word or phrase', 'e.g. Karibu sana', onChanged: (v) => a = v),
          const SizedBox(height: 12),
          ZField('What it means', 'e.g. You are very welcome · Swahili', onChanged: (v) => b = v),
          const SizedBox(height: 18),
          ZButton('Add to my moment', onTap: () {
            setState(() {
              _phrase = a.isEmpty ? null : a;
              _meaning = b;
            });
            Navigator.pop(context);
          }),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- someone's profile

class PersonScreen extends StatelessWidget {
  final String id;
  const PersonScreen(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final u = personOf(id);
    final theirs = posts.where((p) => p.user == id).toList();
    final grid = [for (final p in theirs) ...p.photos, 'zanzibar.jpg', 'amboseli.jpg', 'simien.jpg', 'capetown.jpg', 'drums.jpg'];
    return Scaffold(
      backgroundColor: Z.bg,
      body: ListenableBuilder(
        listenable: app,
        builder: (_, __) => ListView(padding: EdgeInsets.zero, children: [
          SizedBox(
            height: 250,
            child: Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(bottom: 50, child: Image.asset('assets/photos/${theirs.isNotEmpty ? theirs.first.photos.first : 'zanzibar.jpg'}', fit: BoxFit.cover)),
              Positioned.fill(bottom: 50, child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000)])))),
              Positioned(left: 16, top: MediaQuery.of(context).padding.top + 8, child: RoundBtn('back', onTap: () => Navigator.pop(context))),
              Positioned(right: 16, top: MediaQuery.of(context).padding.top + 8, child: const RoundBtn('dots')),
              Positioned(left: 20, bottom: 0, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: PicAvatar(u.photo, size: 96))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(u.name, style: t(22, w: FontWeight.w800)),
                if (u.verified) ...[const SizedBox(width: 6), const ZIcon('verified', size: 20, color: Z.leaf)],
              ]),
              Text('@${u.id} · ${u.from}', style: t(13, c: Z.muted)),
              const SizedBox(height: 10),
              Text(u.bio, style: t(14, w: FontWeight.w400, h: 1.45)),
              const SizedBox(height: 16),
              Row(children: [
                _stat('${theirs.length + 5}', 'moments'),
                _stat(compact(u.followers + (app.following.contains(id) ? 1 : 0)), 'followers'),
                _stat(compact(u.following), 'following'),
                _stat('31', 'countries'),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: FollowBtn(id, small: false)),
                const SizedBox(width: 8),
                Expanded(child: _ghost('chat', 'Message')),
                const SizedBox(width: 8),
                if (theirs.any((x) => x.giftable)) Tap(onTap: () => openGifts(context, theirs.firstWhere((x) => x.giftable)), child: Container(width: 44, height: 42, decoration: BoxDecoration(color: const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(30)), alignment: Alignment.center, child: const ZIcon('gift', size: 20, color: Color(0xFFD38A00)))),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            childAspectRatio: .8,
            children: [for (final g in grid) ClipRRect(borderRadius: Z.r12, child: Image.asset('assets/photos/$g', fit: BoxFit.cover))],
          ),
        ]),
      ),
    );
  }

  Widget _stat(String v, String l) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, style: t(17, w: FontWeight.w800)), Text(l, style: t(12, c: Z.muted))]));
  Widget _ghost(String icon, String label) => Container(
        height: 42,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border, width: 1.3)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [ZIcon(icon, size: 17), const SizedBox(width: 6), Text(label, style: t(14, w: FontWeight.w700))]),
      );
}

/// Feed section used on Home.
class MomentsFeed extends StatefulWidget {
  const MomentsFeed({super.key});
  @override
  State<MomentsFeed> createState() => _MomentsFeedState();
}

class _MomentsFeedState extends State<MomentsFeed> {
  bool _following = false;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final list = _following ? posts.where((p) => app.following.contains(p.user) || p.user == app.username).toList() : posts;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 4),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Moments', style: t(20, w: FontWeight.w800)),
                    Text('Real places, real people, right now', style: t(12.5, c: Z.muted)),
                  ]),
                ),
                Tap(
                  onTap: () => go(context, const CreatePost()),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
                    decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(30)),
                    child: Row(children: [const ZIcon('plus', size: 16, color: Colors.white, stroke: 2.4), const SizedBox(width: 4), Text('Post', style: t(13, w: FontWeight.w700, c: Colors.white))]),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            const StoriesRow(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: Row(children: [
                ZChip('For you', on: !_following, onTap: () => setState(() => _following = false)),
                const SizedBox(width: 8),
                ZChip('Following', on: _following, onTap: () => setState(() => _following = true)),
              ]),
            ),
            if (list.isEmpty)
              Padding(padding: const EdgeInsets.all(30), child: Center(child: Text('Follow travellers to see their moments here.', style: t(13.5, c: Z.muted)))),
            for (final p in list) PostCard(p, key: ValueKey(p.id)),
          ]);
        },
      );
}
