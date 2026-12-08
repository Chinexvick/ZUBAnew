import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'tokens.dart';

/// Nuru's face, drawn in code: white visor head, mint glowing eyes (matches the website bots' palette).
class NuruFace extends StatelessWidget {
  final double size;
  final double glow;
  const NuruFace({super.key, this.size = 90, this.glow = 1});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * .86), painter: _Face(glow));
}

class _Face extends CustomPainter {
  final double glow;
  _Face(this.glow);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // halo
    c.drawCircle(Offset(w / 2, h * .55), w * .62, Paint()..shader = RadialGradient(colors: [Z.glow.withValues(alpha: .45 * glow), Z.glow.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(w / 2, h * .55), radius: w * .62)));
    // antenna
    final ant = Paint()
      ..color = Colors.white
      ..strokeWidth = w * .035
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(w / 2, h * .16), Offset(w / 2, h * .03), ant);
    c.drawCircle(Offset(w / 2, h * .03), w * .045, Paint()..color = Z.lime);
    // head
    final head = RRect.fromRectAndRadius(Rect.fromLTWH(w * .06, h * .16, w * .88, h * .78), Radius.circular(w * .3));
    c.drawRRect(head.shift(Offset(0, h * .03)), Paint()..color = Colors.black.withValues(alpha: .18)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    c.drawRRect(head, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFE4EFEA)]).createShader(head.outerRect));
    // visor
    final visor = RRect.fromRectAndRadius(Rect.fromLTWH(w * .17, h * .32, w * .66, h * .44), Radius.circular(w * .2));
    c.drawRRect(visor, Paint()..color = const Color(0xFF0E1F35));
    // eyes
    for (final x in [w * .36, w * .64]) {
      final eye = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, h * .54), width: w * .1, height: h * .2), Radius.circular(w * .05));
      c.drawRRect(eye.inflate(w * .03), Paint()..color = Z.glow.withValues(alpha: .5 * glow)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .05));
      c.drawRRect(eye, Paint()..color = const Color(0xFFB9F5D4));
    }
    // cheek shine
    c.drawOval(Rect.fromLTWH(w * .16, h * .2, w * .26, h * .08), Paint()..color = Colors.white.withValues(alpha: .9));
  }

  @override
  bool shouldRepaint(_Face o) => o.glow != glow;
}

/// Soft geometric pattern for banners: concentric arcs and dots, inspired by adinkra rhythm, not copied from anything.
class ArcPattern extends CustomPainter {
  final Color color;
  ArcPattern(this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final centre = Offset(s.width * .78, s.height * .62);
    for (var r = 40.0; r < s.width; r += 22) {
      c.drawCircle(centre, r, p);
    }
    final d = Paint()..color = color;
    for (var x = 14.0; x < s.width * .45; x += 16) {
      for (var y = 14.0; y < s.height; y += 16) {
        if (((x + y) ~/ 16) % 3 == 0) c.drawCircle(Offset(x, y), 1.1, d);
      }
    }
  }

  @override
  bool shouldRepaint(ArcPattern o) => false;
}

/// Little voice waveform bars.
class WaveBars extends StatelessWidget {
  final Color color;
  final int n;
  final double h;
  const WaveBars({super.key, this.color = Z.leaf, this.n = 14, this.h = 18});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < n; i++)
            Container(
              width: 2.6,
              height: h * (.3 + .7 * (0.5 + 0.5 * math.sin(i * 1.3)).abs()),
              margin: const EdgeInsets.symmetric(horizontal: 1.2),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
            ),
        ],
      );
}
