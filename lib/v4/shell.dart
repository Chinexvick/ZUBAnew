import 'dart:ui';
import 'package:flutter/material.dart';
import 'explore.dart';
import 'home.dart';
import 'icons.dart';
import 'lessons.dart';
import 'more.dart';
import 'profile.dart';
import 'nuru.dart';
import 'tokens.dart';

/// Space screens leave under their content for the floating bar.
const navRoom = 130.0;

class ZShell extends StatefulWidget {
  final int start;
  const ZShell({super.key, this.start = 0});
  static ZShellState? of(BuildContext c) => c.findAncestorStateOfType<ZShellState>();
  @override
  State<ZShell> createState() => ZShellState();
}

class ZShellState extends State<ZShell> {
  late int tab = widget.start;
  void go(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    const pages = [HomeScreen(), ExploreScreen(), NuruScreen(), LessonsScreen(), GamesScreen(), ProfileScreen()];
    final dark = tab == 2;
    return Scaffold(
      extendBody: true,
      backgroundColor: dark ? Z.navy : Z.bg,
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: ZNav(tab: tab, onTap: go, dark: dark),
    );
  }
}

/// Floating frosted pill with six tabs; the active tab gets its filled icon in brand green.
class ZNav extends StatelessWidget {
  final int tab;
  final bool dark;
  final ValueChanged<int> onTap;
  const ZNav({super.key, required this.tab, required this.onTap, this.dark = false});

  static const items = [
    ('home', 'Home'),
    ('explore', 'Explore'),
    ('nuru', 'Nuru'),
    ('learn', 'Learn'),
    ('games', 'Games'),
    ('user', 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, bottom + 20),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(34), boxShadow: [
          BoxShadow(color: const Color(0xFF0B1930).withValues(alpha: dark ? .45 : .12), blurRadius: 30, offset: const Offset(0, 10)),
        ]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF16263F).withValues(alpha: .78) : Colors.white.withValues(alpha: .84),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: dark ? Colors.white.withValues(alpha: .10) : Colors.white, width: 1.2),
              ),
              child: Row(children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: _Item(icon: items[i].$1, label: items[i].$2, on: i == tab, dark: dark),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final String icon, label;
  final bool on, dark;
  const _Item({required this.icon, required this.label, required this.on, required this.dark});
  @override
  Widget build(BuildContext context) {
    final active = dark ? Z.glow : Z.forest;
    final idle = dark ? const Color(0xFF9AA8BA) : Z.muted;
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .7, end: 1.0).animate(a), child: c),
        child: ZIcon(on ? '$icon.f' : icon, key: ValueKey(on), size: 24, color: on ? active : idle, cut: dark ? const Color(0xFF16263F) : Colors.white),
      ),
      const SizedBox(height: 4),
      Text(label, style: t(10.5, w: on ? FontWeight.w700 : FontWeight.w500, c: on ? active : idle, ls: .1)),
    ]);
  }
}
