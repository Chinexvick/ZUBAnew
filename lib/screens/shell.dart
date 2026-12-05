import 'dart:ui';
import 'package:flutter/material.dart';
import '../ui/zi.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'explore.dart';
import 'home.dart';
import 'learn.dart';
import 'nuru.dart';
import 'pay.dart';
import 'games.dart';
import '../ui/dot_orb.dart';
import 'profile_panel.dart';

/// The six tabs: Home, Explore, Nuru, Learn, Pay and Games.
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
    final pages = <Widget Function()>[
      () => const HomeScreen(),
      () => const ExploreScreen(),
      () => const NuruScreen(),
      () => const LearnScreen(),
      () => const PayScreen(),
      () => const GamesScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tab, children: [for (var i = 0; i < pages.length; i++) _visited.contains(i) ? pages[i]() : const SizedBox()]),
      bottomNavigationBar: GlassNav(tab: _tab, onTap: go),
    );
  }
}

/// Height the floating bar takes, so screens can leave room under their content.
const navSpace = 118.0;

/// The floating "liquid glass" bar: frosted, light-catching edges, one soft lens under the active tab.
class GlassNav extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTap;
  const GlassNav({super.key, required this.tab, required this.onTap});

  static const _items = [
    ['Home', ZI.home],
    ['Explore', ZI.explore],
    ['Nuru', null],
    ['Learn', ZI.learn],
    ['Pay', ZI.wallet],
    ['Games', ZI.gamepad],
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final dark = p.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(34), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? .45 : .16), blurRadius: 30, offset: const Offset(0, 12))]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.compose(
                outer: ImageFilter.blur(sigmaX: 26, sigmaY: 26, tileMode: TileMode.mirror),
                inner: const ColorFilter.matrix(<double>[1.25, -.1, -.1, 0, 0, -.1, 1.25, -.1, 0, 0, -.1, -.1, 1.25, 0, 0, 0, 0, 0, 1, 0]),
              ),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(34),
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? [Colors.white.withValues(alpha: .20), Colors.white.withValues(alpha: .07)] : [Colors.white.withValues(alpha: .78), Colors.white.withValues(alpha: .46)]),
                  border: GradientBoxBorder(dark ? [Colors.white.withValues(alpha: .55), Colors.white.withValues(alpha: .06), Colors.white.withValues(alpha: .25)] : [Colors.white, Colors.white.withValues(alpha: .35), Colors.white.withValues(alpha: .9)]),
                ),
                child: LayoutBuilder(builder: (context, box) {
                  final w = box.maxWidth / _items.length;
                  return Stack(children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      left: w * tab + 3,
                      top: 7,
                      width: w - 6,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(27),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: dark ? [Colors.white.withValues(alpha: .26), Colors.white.withValues(alpha: .10)] : [Colors.white, Colors.white.withValues(alpha: .6)]),
                          border: Border.all(color: Colors.white.withValues(alpha: dark ? .32 : .9)),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: dark ? .25 : .08), blurRadius: 10, offset: const Offset(0, 3))],
                        ),
                      ),
                    ),
                    Row(children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(
                          child: Press(
                            onTap: () => onTap(i),
                            scale: .92,
                            child: _NavItem(label: _items[i][0] as String, icon: _items[i][1] as IconData?, active: tab == i, dark: dark),
                          ),
                        ),
                    ]),
                  ]);
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool active, dark;
  const _NavItem({required this.label, required this.icon, required this.active, required this.dark});
  @override
  Widget build(BuildContext context) {
    final on = dark ? Colors.white : Zc.green;
    final off = dark ? Colors.white.withValues(alpha: .62) : const Color(0xFF55606B);
    final c = active ? on : off;
    return SizedBox(
      height: 68,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(height: 26, child: icon == null ? MiniOrb(size: 25, color: active ? null : off) : Icon(icon, size: 24, color: c)),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, style: TextStyle(fontSize: 10.5, letterSpacing: .1, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: c)),
      ]),
    );
  }
}

/// A 1px border painted with a gradient, so the glass edge catches light on one side.
class GradientBoxBorder extends BoxBorder {
  final List<Color> colors;
  const GradientBoxBorder(this.colors);
  @override
  BorderSide get bottom => BorderSide.none;
  @override
  BorderSide get top => BorderSide.none;
  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(1);
  @override
  bool get isUniform => true;
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection, BoxShape shape = BoxShape.rectangle, BorderRadius? borderRadius}) {
    final r = (borderRadius ?? BorderRadius.zero).toRRect(rect).deflate(.5);
    canvas.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors).createShader(rect));
  }

  @override
  ShapeBorder scale(double t) => this;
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
