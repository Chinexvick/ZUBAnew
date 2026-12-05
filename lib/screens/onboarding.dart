import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'auth.dart';
import 'questions.dart';

class _Slide {
  final String video, a, b, body;
  const _Slide(this.video, this.a, this.b, this.body);
}

const _slides = [
  _Slide('assets/video/onb_welcome.mp4', 'Experience Africa,', 'one story at a time.', 'Languages, places, food and people. All in one app.'),
  _Slide('assets/video/onb_learn.mp4', 'Learn any', 'African language.', 'Lessons from beginner to pro with phrases used at home, market, and work.'),
  _Slide('assets/video/onb_discover.mp4', 'Discover Africa,', 'place by place.', '700 places in 55 countries, each with history and photos.'),
  _Slide('assets/video/onb_meet.mp4', 'Meet people.', 'Share the moment.', 'Share trips, go live, host rooms, and send gifts. Your wallet is built in.'),
];

/// Full-screen video onboarding, in the style of the reference video.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _ctrls = <int, VideoPlayerController>{};
  final _page = PageController();
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _prepare(0);
    _prepare(1);
  }

  Future<void> _prepare(int i) async {
    if (i >= _slides.length || _ctrls.containsKey(i)) return;
    final c = VideoPlayerController.asset(_slides[i].video, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    _ctrls[i] = c;
    await c.initialize();
    await c.setLooping(true);
    await c.setVolume(0);
    if (i == _i) c.play();
    if (mounted) setState(() {});
  }

  void _go(int i) {
    setState(() => _i = i);
    for (final e in _ctrls.entries) {
      e.key == i ? e.value.play() : e.value.pause();
    }
    _prepare(i + 1);
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    _page.dispose();
    super.dispose();
  }

  void _next() {
    if (_i < _slides.length - 1) {
      _page.nextPage(duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic);
    } else {
      Navigator.of(context).pushReplacement(fade(const Questions()));
    }
  }

  Widget _darkPill(String t, VoidCallback onTap) => Press(
        onTap: onTap,
        child: Glass(
          radius: 40,
          tint: const Color(0xCC2A2A2A),
          border: Border.all(color: Colors.white12),
          padding: const EdgeInsets.symmetric(vertical: 17),
          child: Center(child: Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = _slides[_i];
    final last = _i == _slides.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        PageView.builder(
          controller: _page,
          itemCount: _slides.length,
          onPageChanged: _go,
          itemBuilder: (_, i) {
            final c = _ctrls[i];
            return AnimatedOpacity(
              opacity: c?.value.isInitialized == true ? 1 : 0,
              duration: const Duration(milliseconds: 500),
              child: c?.value.isInitialized == true
                  ? FittedBox(fit: BoxFit.cover, child: SizedBox(width: c!.value.size.width, height: c.value.size.height, child: VideoPlayer(c)))
                  : const SizedBox(),
            );
          },
        ),
        // cinematic fade into the dark panel at the bottom
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, .22, .5, .78], colors: [
                Colors.black.withValues(alpha: .45),
                Colors.transparent,
                Colors.transparent,
                Colors.black.withValues(alpha: .92),
              ]),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Image.asset('assets/img/logo.png', width: 30),
                const SizedBox(width: 8),
                const Text('ZuaLingo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18, letterSpacing: -.3)),
                const Spacer(),
                if (!last)
                  Press(
                    onTap: () => _page.animateToPage(_slides.length - 1, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic),
                    child: const Glass(radius: 30, padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8), tint: Color(0x33000000), child: Text('Skip', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  ),
              ]),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(a), child: c)),
                child: Column(key: ValueKey(_i), children: [
                  Headline(s.a, s.b, size: 40, color: Colors.white, align: TextAlign.center),
                  const SizedBox(height: 12),
                  Text(s.body, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .78), fontSize: 15, height: 1.45)),
                ]),
              ),
              const SizedBox(height: 22),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var k = 0; k < _slides.length; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: k == _i ? 22 : 6,
                    height: 6,
                    decoration: BoxDecoration(color: k == _i ? Colors.white : Colors.white38, borderRadius: BorderRadius.circular(6)),
                  ),
              ]),
              const SizedBox(height: 22),
              // the video's signature control: arrows either side of the main pill
              Container(
                height: 62,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40)),
                child: Row(children: [
                  Press(
                    onTap: _i == 0 ? null : () => _page.previousPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic),
                    child: AnimatedOpacity(
                      opacity: _i == 0 ? .25 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: Container(width: 52, height: 52, decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle), child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20)),
                    ),
                  ),
                  Expanded(
                    child: Press(
                      onTap: _next,
                      child: Center(child: Text(_i == 0 ? 'Get started' : (last ? "Let's go!" : 'Next'), style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 16))),
                    ),
                  ),
                  Press(onTap: _next, child: Container(width: 52, height: 52, decoration: const BoxDecoration(color: Zc.green, shape: BoxShape.circle), child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20))),
                ]),
              ),
              const SizedBox(height: 12),
              _darkPill('Create an account', () => Navigator.of(context).push(fade(const AuthScreen(login: false)))),
              const SizedBox(height: 10),
              _darkPill('Login', () => Navigator.of(context).push(fade(const AuthScreen(login: true)))),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Image.asset('assets/img/zuba.png', width: 16),
                const SizedBox(width: 6),
                Text('Powered by ZUBA', style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
