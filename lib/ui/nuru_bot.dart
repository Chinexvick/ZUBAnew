import 'package:flutter/material.dart';
import 'dot_orb.dart';

/// Nuru everywhere in the app is the dot orb: no head, no face, no icon. This keeps the old call sites working.
class NuruBot extends StatelessWidget {
  final String emotion;
  final bool talking, listening;
  final ValueNotifier<double>? level;
  final double size;
  final bool aura;
  final Offset look;
  final bool? dark;
  const NuruBot({super.key, this.emotion = 'happy', this.talking = false, this.listening = false, this.level, this.size = 220, this.aura = true, this.look = Offset.zero, this.dark});
  @override
  Widget build(BuildContext context) {
    final mode = talking ? OrbMode.speaking : listening ? OrbMode.listening : emotion == 'thinking' ? OrbMode.thinking : OrbMode.idle;
    if (level == null) return DotOrb(size: size, mode: mode, level: talking ? .5 : 0);
    return ValueListenableBuilder<double>(valueListenable: level!, builder: (_, v, __) => DotOrb(size: size, mode: mode, level: v));
  }
}

class NuruOrb extends StatelessWidget {
  final double size;
  const NuruOrb({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => MiniOrb(size: size);
}
