import 'dart:async';
import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../core/theme.dart';
import 'kit.dart';
import 'zi.dart';

/// In-app YouTube player. If YouTube refuses the first origin (errors 101, 150 and 153 usually mean a
/// bad or missing referrer inside a WebView), it retries once through the privacy-enhanced host, and if
/// that fails too it shows a calm message in place of a blank black box.
class YtPlayer extends StatefulWidget {
  final String id;
  final double aspect;
  final VoidCallback? onNext;
  const YtPlayer({super.key, required this.id, this.aspect = 16 / 9, this.onNext});
  @override
  State<YtPlayer> createState() => _YtPlayerState();
}

class _YtPlayerState extends State<YtPlayer> {
  static const _origins = ['https://www.youtube.com', 'https://www.youtube-nocookie.com'];
  int _try = 0;
  bool _failed = false;
  late YoutubePlayerController _c;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _make();
  }

  @override
  void didUpdateWidget(YtPlayer old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _try = 0;
      _failed = false;
      _sub?.cancel();
      _c.close();
      _make();
    }
  }

  void _make() {
    _c = YoutubePlayerController.fromVideoId(
      videoId: widget.id,
      autoPlay: true,
      params: YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true, playsInline: true, origin: _origins[_try], showControls: true, enableCaption: false),
    );
    _sub = _c.listen((v) {
      if (v.error != YoutubeError.none && mounted && !_failed) {
        if (_try + 1 < _origins.length) {
          _try++;
          _sub?.cancel();
          _c.close();
          setState(_make);
        } else {
          setState(() => _failed = true);
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _c.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (_failed) {
      return AspectRatio(
        aspectRatio: widget.aspect,
        child: Container(
          color: p.card2,
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(ZI.play, color: p.sub, size: 34),
            const SizedBox(height: 10),
            Text('This video can only be watched on YouTube', textAlign: TextAlign.center, style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('The creator turned off playing it inside other apps.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 13)),
            if (widget.onNext != null) ...[
              const SizedBox(height: 12),
              Press(onTap: widget.onNext, child: Pill('Watch another')),
            ],
          ]),
        ),
      );
    }
    return YoutubePlayer(key: ValueKey('${widget.id}$_try'), controller: _c, aspectRatio: widget.aspect);
  }
}
