import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/item.dart';
import 'kit.dart';
import 'zi.dart';

/// Where a card's picture comes from. Places and people have an Unsplash photo, dishes use their video thumbnail.
String? imgOf(Map c, {bool big = true}) {
  final ph = c['photo'];
  if (ph is Map) return (big ? ph['img'] : (ph['thumb'] ?? ph['img'])) as String?;
  final t = c['thumb'];
  if (t is Map) return t['thumb'] as String?;
  if (t is String) return t;
  return null;
}

String? lowOf(Map c) {
  final t = c['thumb'];
  if (t is Map) return t['thumbLow'] as String?;
  return c['thumbLow'] as String?;
}

Color? hexOf(Map c) {
  final h = (c['photo'] is Map ? c['photo']['color'] : null) as String?;
  if (h == null || h.length != 7) return null;
  return Color(int.parse('FF${h.substring(1)}', radix: 16));
}

String kicker(Map c) => switch (c['type']) {
      'place' => '${(c['cat'] ?? 'place').toString().toUpperCase()} · ${c['country'] ?? ''}',
      'food' => 'DISH · ${c['country'] ?? ''}',
      'tribe' => 'PEOPLE · ${c['region'] ?? ''}',
      _ => 'VIDEO',
    };

String title(Map c) => (c['name'] ?? c['title'] ?? '') as String;

String views(num n) {
  if (n >= 1e6) return '${(n / 1e6).toStringAsFixed(n >= 1e7 ? 0 : 1)}M';
  if (n >= 1e3) return '${(n / 1e3).toStringAsFixed(n >= 1e4 ? 0 : 1)}K';
  return '$n';
}

void openCard(BuildContext context, Map c) {
  if (c['type'] == 'video') {
    Navigator.of(context).push(fade(VideoScreen(id: c['id'], seed: c)));
  } else {
    Navigator.of(context).push(fade(ItemScreen(type: c['type'], id: c['id'], seed: c)));
  }
}

/// A picture that falls back to a lower-quality version when the high one is missing.
class SmartImg extends StatelessWidget {
  final Map card;
  final BoxFit fit;
  const SmartImg(this.card, {super.key, this.fit = BoxFit.cover});
  @override
  Widget build(BuildContext context) {
    final url = imgOf(card);
    final low = lowOf(card);
    final bg = context.p.dark ? const Color(0xFF262626) : const Color(0xFFEFEFEF);
    if (url == null) return _Blank(card, bg);
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 260),
      placeholder: (_, __) => ColoredBox(color: bg),
      errorWidget: (_, __, ___) => low == null ? _Blank(card, bg) : CachedNetworkImage(imageUrl: low, fit: fit, errorWidget: (_, __, ___) => _Blank(card, bg)),
    );
  }
}

/// No photo yet: a calm brand gradient with the first letter, never a broken picture.
class _Blank extends StatelessWidget {
  final Map card;
  final Color bg;
  const _Blank(this.card, this.bg);
  @override
  Widget build(BuildContext context) {
    final t = title(card);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [const Color(0xFFF3F3F3), bg])),
      child: Center(child: Text(t.isEmpty ? '' : t[0], style: display(54, color: const Color(0xFFBDBDBD)))),
    );
  }
}

const _scrim = DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC000000)], stops: [.4, 1])));

/// Pinterest-style card: the photo stays clean, the words sit underneath on white. The big pager card
/// (large) keeps a soft neutral fade at the bottom so its words stay readable.
class StoryCard extends StatelessWidget {
  final Map c;
  final double? width;
  final double aspect;
  final bool large;
  const StoryCard(this.c, {super.key, this.width, this.aspect = 1.6, this.large = false});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (large) {
      return Press(
        onTap: () => openCard(context, c),
        child: SizedBox(
          width: width,
          child: AspectRatio(
            aspectRatio: aspect,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(fit: StackFit.expand, children: [
                SmartImg(c),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0x99000000)], stops: [.55, 1]))),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 18,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(kicker(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(title(c), maxLines: 2, overflow: TextOverflow.ellipsis, style: display(25, color: Colors.white)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
    }
    return Press(
      onTap: () => openCard(context, c),
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          AspectRatio(aspectRatio: aspect, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: SmartImg(c))),
          const SizedBox(height: 8),
          Text(title(c), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 14.5, height: 1.25)),
          const SizedBox(height: 2),
          Text(kicker(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.sub, fontSize: 12.5)),
        ]),
      ),
    );
  }
}

/// A video: sharp 16:9 thumbnail, length, and who made it.
class VideoTile extends StatelessWidget {
  final Map v;
  final double? width;
  const VideoTile(this.v, {super.key, this.width});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Press(
      onTap: () => openCard(context, v),
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(fit: StackFit.expand, children: [
                SmartImg(v),
                _scrim,
                Center(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .5))),
                    child: const Icon(ZI.play, color: Colors.white, size: 22),
                  ),
                ),
                if ((v['dur'] ?? '').toString().isNotEmpty)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: Colors.black.withValues(alpha: .7), borderRadius: BorderRadius.circular(7)), child: Text(v['dur'], style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(v['title'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 14, height: 1.25)),
          const SizedBox(height: 2),
          Text('${v['channel'] ?? ''} · ${views((v['views'] ?? 0) as num)} views', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.sub, fontSize: 12)),
        ]),
      ),
    );
  }
}

/// Horizontal rail with the same rhythm everywhere: 20px in, 12px between.
class Rail extends StatelessWidget {
  final double height;
  final List<Widget> children;
  const Rail({super.key, required this.height, required this.children});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(padding: const EdgeInsets.symmetric(horizontal: 20), scrollDirection: Axis.horizontal, itemCount: children.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => children[i]),
      );
}

/// A person or people: round photo (or initial) and name.
class PeopleDot extends StatelessWidget {
  final Map c;
  const PeopleDot(this.c, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Press(
      onTap: () => openCard(context, c),
      child: SizedBox(
        width: 84,
        child: Column(children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.dark ? Zc.lime.withValues(alpha: .5) : Zc.leaf, width: 2)),
            padding: const EdgeInsets.all(3),
            child: ClipOval(child: SmartImg(c)),
          ),
          const SizedBox(height: 8),
          Text(title(c), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    );
  }
}
