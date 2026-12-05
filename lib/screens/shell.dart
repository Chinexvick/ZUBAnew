import 'dart:math';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'explore.dart';
import 'home.dart';
import 'learn.dart';
import 'nuru.dart';
import 'profile_panel.dart';

/// The four tabs: Home, Explore, Learn and Nuru.
class Shell extends StatefulWidget {
  final int start;
  const Shell({super.key, this.start = 0});
  static _ShellState? of(BuildContext c) => c.findAncestorStateOfType<_ShellState>();
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int _tab = widget.start;
  final _visited = <int>{};

  void go(int i) {
    store.tap();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(_tab);
    final pages = [const HomeScreen(), const ExploreScreen(), const LearnScreen(), const NuruScreen()];
    final nuru = _tab == 3;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tab, children: [for (var i = 0; i < 4; i++) _visited.contains(i) ? pages[i] : const SizedBox()]),
      bottomNavigationBar: nuru ? null : _NavBar(tab: _tab, onTap: go),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTap;
  const _NavBar({required this.tab, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    // The video's bar: a dark glass pill, icons with small labels, the glowing AI orb raised in the middle.
    Widget item(int i, IconData on, IconData off, String label) {
      final active = tab == i;
      final c = active ? (p.dark ? Colors.white : Zc.green) : p.sub;
      return Expanded(
        child: Press(
          onTap: () => onTap(i),
          child: SizedBox(
            height: 64,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedScale(scale: active ? 1.12 : 1, duration: const Duration(milliseconds: 220), child: Icon(active ? on : off, size: 24, color: c)),
              const SizedBox(height: 3),
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: c)),
            ]),
          ),
        ),
      );
    }

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: LayoutBuilder(builder: (context, box) => SizedBox(
        height: 84,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
          Glass(
            radius: 36,
            blur: 24,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            tint: p.dark ? const Color(0xE6202020) : Colors.white.withValues(alpha: .92),
            border: Border.all(color: p.dark ? Colors.white10 : Colors.black.withValues(alpha: .06)),
            child: Row(children: [
              item(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
              item(1, Icons.explore_rounded, Icons.explore_outlined, 'Explore'),
              const Expanded(child: SizedBox()),
              item(2, Icons.auto_stories_rounded, Icons.auto_stories_outlined, 'Learn'),
            ]),
          ),
          // Nuru's orb sits raised in its slot, like the AI button in the video
          Positioned(
            left: 6 + (box.maxWidth - 12) * 2.5 / 4 - 35,
            bottom: 22,
            child: Press(
              onTap: () => onTap(3),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(shape: BoxShape.circle, color: p.dark ? const Color(0xFF141414) : Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 14, offset: const Offset(0, 6))]),
                child: const NuruOrb(size: 60),
              ),
            ),
          ),
        ]),
      )),
    );
  }
}

/// The glowing orb that stands for Nuru in the nav bar (the video's AI button, in Nuru's green).
class NuruOrb extends StatefulWidget {
  final double size;
  const NuruOrb({super.key, this.size = 52});
  @override
  State<NuruOrb> createState() => _NuruOrbState();
}

class _NuruOrbState extends State<NuruOrb> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) {
        final t = _a.value * 2 * pi;
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(transform: GradientRotation(t), colors: const [Zc.lime, Zc.leaf, Color(0xFF0B3D14), Zc.lime]),
            boxShadow: [BoxShadow(color: Zc.lime.withValues(alpha: .45 + .2 * sin(t * 2)), blurRadius: 18, spreadRadius: 1)],
          ),
          child: Container(
            margin: const EdgeInsets.all(3),
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF101410)),
            alignment: Alignment.center,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final dx in [-1, 1])
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: s * .1,
                  height: s * (.16 + .03 * sin(t * 3 + dx)),
                  decoration: BoxDecoration(color: Zc.lime, borderRadius: BorderRadius.circular(s), boxShadow: const [BoxShadow(color: Zc.lime, blurRadius: 6)]),
                ),
            ]),
          ),
        );
      },
    );
  }
}

/// Header used on every tab: greeting/title on the left, the profile picture on the right.
class TopBar extends StatelessWidget {
  final Widget title;
  final List<Widget> actions;
  final bool onImage;
  const TopBar({super.key, required this.title, this.actions = const [], this.onImage = false});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 16, 6),
        child: Row(children: [
          Expanded(child: title),
          ...actions,
          const SizedBox(width: 8),
          Press(
            onTap: () => showProfilePanel(context),
            child: Hero(tag: 'me-avatar', child: Avatar(store.user?['photo'], store.user?['name'] ?? store.user?['username'] ?? '', size: 44, ring: true)),
          ),
        ]),
      ),
    );
  }
}
