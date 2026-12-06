import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Nuru, drawn as a disc of soft dots. It breathes while idle, ripples while listening and
/// pulses with the voice while talking, shifting through the brand colours as it speaks.
class DotOrb extends StatefulWidget {
  final double size;
  final double level; // 0..1, how loud the voice is right now
  final OrbMode mode;
  const DotOrb({super.key, this.size = 220, this.level = 0, this.mode = OrbMode.idle});
  @override
  State<DotOrb> createState() => _DotOrbState();
}

enum OrbMode { idle, listening, thinking, speaking }

class _DotOrbState extends State<DotOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.p.dark || true;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _OrbPainter(_c.value * 2 * pi, widget.level, widget.mode, dark)),
      ),
    );
  }
}

const _palette = [Color(0xFFFF4D5E), Color(0xFF2DBE2A), Color(0xFFCAFFD2), Color(0xFF3DDCC8), Color(0xFFF5D547), Color(0xFFFF4D5E)];

Color _grad(double t) {
  t = (t % 1 + 1) % 1 * (_palette.length - 1);
  final i = t.floor();
  return Color.lerp(_palette[i], _palette[i + 1], t - i)!;
}

class _OrbPainter extends CustomPainter {
  final double t, level;
  final OrbMode mode;
  final bool dark;
  _OrbPainter(this.t, this.level, this.mode, this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width / 2;
    final speaking = mode == OrbMode.speaking;
    final listening = mode == OrbMode.listening;
    final thinking = mode == OrbMode.thinking;
    final energy = speaking ? .35 + .65 * level : listening ? .25 + .5 * level : thinking ? .3 : .12;
    // soft glow behind the dots
    final glow = _grad(t / (2 * pi) * 1.5);
    canvas.drawCircle(c, R * .98, Paint()..shader = RadialGradient(colors: [glow.withValues(alpha: .20 * (.5 + energy)), glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: R)));
    const rings = [0, 1, 2, 3, 4, 5, 6, 7];
    final paint = Paint();
    for (final r in rings) {
      final rr = r == 0 ? 0.0 : r / 7.4;
      final n = r == 0 ? 1 : 6 * r;
      for (var k = 0; k < n; k++) {
        final a = k / n * 2 * pi + (r.isEven ? t : -t) * (thinking ? 2.2 : .6) * .5;
        // a travelling wave through the rings, faster and taller when the voice is loud
        final wave = sin(rr * 7 - t * (speaking ? 9 : listening ? 6 : thinking ? 7 : 3) + a * (thinking ? 3 : 0));
        final lift = .5 + .5 * wave;
        final dist = rr * R * (.86 + .1 * energy * wave);
        final p = c + Offset(cos(a), sin(a)) * dist;
        final rad = R * (.026 + .03 * energy * lift + .012 * (1 - rr));
        final col = _grad(rr * .55 + t / (2 * pi) * (speaking ? 2.2 : .6) + (speaking ? lift * .2 : 0));
        paint.color = col.withValues(alpha: (.35 + .65 * lift).clamp(.25, 1.0));
        canvas.drawCircle(p, rad, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_OrbPainter o) => true;
}

/// A tiny version for the nav bar: five dots that keep a calm rhythm.
class MiniOrb extends StatefulWidget {
  final double size;
  final Color? color;
  const MiniOrb({super.key, this.size = 26, this.color});
  @override
  State<MiniOrb> createState() => _MiniOrbState();
}

class _MiniOrbState extends State<MiniOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(size: Size.square(widget.size), painter: _MiniPainter(_c.value * 2 * pi, widget.color)),
      );
}

class _MiniPainter extends CustomPainter {
  final double t;
  final Color? color;
  _MiniPainter(this.t, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width / 2;
    final p = Paint();
    p.color = (color ?? _grad(t / (2 * pi))).withValues(alpha: 1);
    canvas.drawCircle(c, R * .2, p);
    for (var k = 0; k < 6; k++) {
      final a = k / 6 * 2 * pi + t * .6;
      final w = .5 + .5 * sin(t * 2 + k);
      p.color = (color ?? _grad(t / (2 * pi) + k / 6)).withValues(alpha: .55 + .45 * w);
      canvas.drawCircle(c + Offset(cos(a), sin(a)) * R * .72, R * (.11 + .06 * w), p);
    }
  }

  @override
  bool shouldRepaint(_MiniPainter o) => true;
}
