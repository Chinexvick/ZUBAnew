import 'package:flutter/material.dart';
import 'art.dart';
import 'icons.dart';
import 'shell.dart';
import 'tokens.dart';

/// Nuru voice screen (UI only): dark, glowing, listening state.
class NuruScreen extends StatelessWidget {
  const NuruScreen({super.key});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -.25), radius: 1.1, colors: [Color(0xFF14403A), Color(0xFF0B1930)]),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                _glassBtn('back'),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: .12))),
                  child: Row(children: [
                    Container(width: 7, height: 7, decoration: const BoxDecoration(color: Z.glow, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text('Voice', style: t(12.5, w: FontWeight.w700, c: Colors.white)),
                    Text('  ·  Chat', style: t(12.5, w: FontWeight.w500, c: Colors.white54)),
                  ]),
                ),
                const Spacer(),
                _glassBtn('more'),
              ]),
            ),
            const Spacer(),
            Text('Hey Amara,', style: t(16, w: FontWeight.w500, c: Colors.white60)),
            const SizedBox(height: 4),
            Text('I’m listening…', style: t(28, w: FontWeight.w800, c: Colors.white)),
            const SizedBox(height: 36),
            SizedBox(
              width: 260,
              height: 260,
              child: Stack(alignment: Alignment.center, children: [
                for (final r in [260.0, 210.0, 165.0])
                  Container(width: r, height: r, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Z.glow.withValues(alpha: .12 + (260 - r) / 900)))),
                const NuruFace(size: 150),
              ]),
            ),
            const SizedBox(height: 28),
            const WaveBars(color: Z.glow, n: 26, h: 30),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34),
              child: Text('“How do I say good morning in Yorùbá?”', textAlign: TextAlign.center, style: t(15, c: Colors.white.withValues(alpha: .85), w: FontWeight.w500, h: 1.4)),
            ),
            const Spacer(),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [for (final s in ['Teach me Swahili', 'Say it in Zulu', 'Quiz me', 'Translate a sign']) _suggest(s)],
              ),
            ),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _glassBtn('chat', size: 52),
              const SizedBox(width: 22),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Z.glow, boxShadow: [BoxShadow(color: Z.glow.withValues(alpha: .55), blurRadius: 30)]),
                alignment: Alignment.center,
                child: const ZIcon('mic', size: 32, color: Z.navy, stroke: 2.2),
              ),
              const SizedBox(width: 22),
              _glassBtn('translate', size: 52),
            ]),
            SizedBox(height: navRoom + 14 + MediaQuery.of(context).padding.bottom),
          ]),
        ),
      );

  Widget _glassBtn(String icon, {double size = 44}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .08), border: Border.all(color: Colors.white.withValues(alpha: .12))),
        alignment: Alignment.center,
        child: ZIcon(icon, size: size * .45, color: Colors.white),
      );

  Widget _suggest(String s) => Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withValues(alpha: .12))),
        child: Text(s, style: t(12.5, w: FontWeight.w600, c: Colors.white)),
      );
}
