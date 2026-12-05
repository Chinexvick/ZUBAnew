import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Nuru's head, drawn live in the app's own colours: glossy black in dark mode, soft white in light mode.
/// The glowing face blinks, looks around, talks in time with the voice and changes expression.
class NuruBot extends StatefulWidget {
  final String emotion;
  final bool talking;
  final bool listening;
  final ValueNotifier<double>? level; // voice loudness 0..1
  final double size;
  final bool aura;
  final Offset look; // -1..1, where Nuru looks
  final bool? dark; // force a shell colour; defaults to the theme
  const NuruBot({super.key, this.emotion = 'happy', this.talking = false, this.listening = false, this.level, this.size = 220, this.aura = true, this.look = Offset.zero, this.dark});
  @override
  State<NuruBot> createState() => _NuruBotState();
}

class _NuruBotState extends State<NuruBot> with TickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  late final AnimationController _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  final _rnd = Random();
  double _lvl = 0;

  @override
  void initState() {
    super.initState();
    _scheduleBlink();
    widget.level?.addListener(_onLevel);
  }

  void _onLevel() => _lvl = _lvl * .55 + (widget.level!.value) * .45;

  void _scheduleBlink() async {
    while (mounted) {
      await Future.delayed(Duration(milliseconds: 1800 + _rnd.nextInt(3200)));
      if (!mounted) return;
      await _blink.forward();
      if (!mounted) return;
      await _blink.reverse();
      if (_rnd.nextDouble() < .2 && mounted) {
        await _blink.forward();
        if (mounted) await _blink.reverse();
      }
    }
  }

  @override
  void didUpdateWidget(covariant NuruBot old) {
    super.didUpdateWidget(old);
    if (old.emotion != widget.emotion) _pop.forward(from: 0);
    if (old.level != widget.level) {
      old.level?.removeListener(_onLevel);
      widget.level?.addListener(_onLevel);
    }
  }

  @override
  void dispose() {
    widget.level?.removeListener(_onLevel);
    _t.dispose();
    _blink.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark ?? Theme.of(context).brightness == Brightness.dark;
    final s = widget.size * .62; // head width
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_t, _blink, _pop]),
        builder: (context, _) {
          final sec = _t.value * 60;
          final e = widget.emotion;
          final excited = e == 'excited' || e == 'laughing';
          final bob = sin(sec * 2.2) * s * .02 + (excited ? -(sin(sec * 9).abs()) * s * .05 : 0);
          var tilt = sin(sec * 1.1) * .03;
          if (e == 'curious' || e == 'thinking') tilt += .12;
          if (e == 'empathetic') tilt -= .09;
          if (widget.listening) tilt += sin(sec * 1.6) * .04;
          final pop = Curves.elasticOut.transform(_pop.isAnimating || _pop.value > 0 ? _pop.value : 1);
          final talk = widget.talking ? (widget.level != null ? _lvl : (.35 + .35 * sin(sec * 17).abs() * (.6 + .4 * sin(sec * 5)))) : 0.0;
          final glow = .55 + .45 * sin(sec * 3).abs() + (widget.talking ? talk * .5 : 0) + (widget.listening ? .3 : 0);
          return SizedBox(
            width: s * 1.5,
            height: s * 1.42,
            child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              if (widget.aura)
                Container(
                  width: s * 1.5,
                  height: s * 1.5,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Zc.lime.withValues(alpha: (dark ? .16 : .12) * glow), Colors.transparent])),
                ),
              Transform.translate(
                offset: Offset(0, bob + s * .08),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(
                    scale: 1 + (1 - pop) * .1,
                    child: SizedBox(
                      width: s * 1.22,
                      height: s * 1.2,
                      child: CustomPaint(painter: _Head(dark: dark, glow: glow.clamp(0, 1.6).toDouble())),
                    ),
                  ),
                ),
              ),
              // the face lives inside the visor
              Transform.translate(
                offset: Offset(0, bob + s * .08),
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(
                    scale: 1 + (1 - pop) * .1,
                    child: Padding(
                      padding: EdgeInsets.only(top: s * .336),
                      child: SizedBox(
                        width: s * .76,
                        height: s * .47,
                        child: CustomPaint(painter: _Face(emotion: widget.listening && e == 'happy' ? 'listening' : e, blink: _blink.value, talk: talk, t: sec, look: widget.look)),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

/// The shell: a soft dome, headphones with glowing rings, an antenna light and a glossy visor.
class _Head extends CustomPainter {
  final bool dark;
  final double glow;
  _Head({required this.dark, required this.glow});

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final cx = w / 2;
    final head = Rect.fromCenter(center: Offset(cx, h * .6), width: w * .8, height: h * .72);
    final shellA = dark ? const Color(0xFF3A3A3C) : Colors.white;
    final shellB = dark ? const Color(0xFF111111) : const Color(0xFFDCE5DF);

    // antenna
    final stem = Paint()
      ..color = dark ? const Color(0xFF2A2A2A) : const Color(0xFFB9C4BD)
      ..strokeWidth = w * .03
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final top = Offset(cx, head.top + h * .02);
    final tip = Offset(cx + w * .07, head.top - h * .13);
    c.drawPath(Path()..moveTo(top.dx, top.dy)..quadraticBezierTo(cx - w * .01, head.top - h * .1, tip.dx, tip.dy), stem);
    c.drawCircle(tip, w * .075, Paint()..color = Zc.lime.withValues(alpha: .55 * glow)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .05));
    c.drawCircle(tip, w * .05, Paint()..shader = RadialGradient(colors: const [Color(0xFFE9FFCF), Zc.lime, Color(0xFF4CC21E)], stops: const [0, .45, 1]).createShader(Rect.fromCircle(center: tip, radius: w * .05)));

    // shadow under the head
    c.drawOval(Rect.fromCenter(center: Offset(cx, head.bottom + h * .03), width: w * .55, height: h * .06), Paint()..color = Colors.black.withValues(alpha: dark ? .5 : .14)..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .03));

    // headphones
    for (final side in [-1.0, 1.0]) {
      final ec = Offset(cx + side * head.width * .5, head.center.dy + h * .02);
      final cup = Rect.fromCenter(center: ec, width: w * .17, height: h * .3);
      c.drawRRect(RRect.fromRectAndRadius(cup, Radius.circular(w * .08)), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: dark ? [const Color(0xFF2B2B2B), const Color(0xFF0A0A0A)] : [const Color(0xFFF7FAF8), const Color(0xFFC9D4CD)]).createShader(cup));
      final ring = RRect.fromRectAndRadius(cup.deflate(w * .025), Radius.circular(w * .06));
      c.drawRRect(ring, Paint()..color = Zc.lime.withValues(alpha: .45 * glow)..style = PaintingStyle.stroke..strokeWidth = w * .03..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .02));
      c.drawRRect(ring, Paint()..color = Zc.lime..style = PaintingStyle.stroke..strokeWidth = w * .012);
      // the "Z"
      final z = Rect.fromCenter(center: ec, width: w * .05, height: h * .07);
      c.drawPath(Path()..moveTo(z.left, z.top)..lineTo(z.right, z.top)..lineTo(z.left, z.bottom)..lineTo(z.right, z.bottom), Paint()..color = Zc.lime..style = PaintingStyle.stroke..strokeWidth = w * .012..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    }

    // dome
    final rr = RRect.fromRectAndRadius(head, Radius.elliptical(head.width * .5, head.height * .52));
    c.drawRRect(rr, Paint()..shader = RadialGradient(center: const Alignment(-.35, -.55), radius: 1.05, colors: [shellA, shellB]).createShader(head));
    // rim light
    c.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = w * .006..color = dark ? Colors.white.withValues(alpha: .12) : Colors.white.withValues(alpha: .9));
    if (!dark) c.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = w * .004..color = Colors.black.withValues(alpha: .06));

    // visor
    final v = Rect.fromCenter(center: Offset(cx, head.center.dy + h * .04), width: head.width * .78, height: head.height * .55);
    final vr = RRect.fromRectAndRadius(v, Radius.circular(v.height * .45));
    c.drawRRect(vr.inflate(w * .012), Paint()..color = dark ? Colors.black.withValues(alpha: .6) : const Color(0xFFBFCBC3));
    c.drawRRect(vr, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: const [Color(0xFF1B1F1B), Color(0xFF050605)]).createShader(v));
    // glass sheen
    final sheen = Path()
      ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(v.left + v.width * .08, v.top + v.height * .07, v.width * .5, v.height * .18), Radius.circular(v.height)));
    c.drawPath(sheen, Paint()..shader = LinearGradient(colors: [Colors.white.withValues(alpha: .16), Colors.white.withValues(alpha: 0)]).createShader(v));
  }

  @override
  bool shouldRepaint(covariant _Head o) => o.dark != dark || (o.glow - glow).abs() > .02;
}

class _Face extends CustomPainter {
  final String emotion;
  final double blink, talk, t;
  final Offset look;
  _Face({required this.emotion, required this.blink, required this.talk, required this.t, required this.look});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h * .42)));
    // gentle screen sheen so the face sits *inside* the glass
    canvas.drawRect(Offset.zero & size, Paint()..shader = RadialGradient(center: const Alignment(0, .1), radius: .9, colors: [Zc.lime.withValues(alpha: .07), Colors.transparent]).createShader(Offset.zero & size));

    final idleLook = Offset(sin(t * .7) * .04, sin(t * .5) * .03);
    var lk = look + idleLook;
    if (emotion == 'thinking') lk += const Offset(.18, -.22);
    if (emotion == 'listening') lk += const Offset(0, -.08);
    final cx = w / 2 + lk.dx * w * .25, cy = h * .46 + lk.dy * h * .3;
    final gap = w * .2, er = h * .16;
    final l = Offset(cx - gap, cy), r = Offset(cx + gap, cy);
    final stroke = h * .075;

    final glow = Paint()
      ..color = Zc.lime.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 2.2
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.2);
    final line = Paint()
      ..color = const Color(0xFFB9FF8A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillGlow = Paint()
      ..color = Zc.lime.withValues(alpha: .6)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.4);
    final fill = Paint()..color = const Color(0xFFB9FF8A);

    void both(Path p) {
      canvas.drawPath(p, glow);
      canvas.drawPath(p, line);
    }

    void dot(Offset c, double rx, double ry) {
      final rect = Rect.fromCenter(center: c, width: rx * 2, height: max(ry * 2 * (1 - blink * .9), stroke * .8));
      canvas.drawOval(rect.inflate(stroke * .3), fillGlow);
      canvas.drawOval(rect, fill);
      // little highlight makes the eyes feel alive
      if (blink < .5) canvas.drawCircle(c + Offset(-rx * .3, -ry * .35), rx * .22, Paint()..color = Colors.white.withValues(alpha: .85));
    }

    Path arcUp(Offset c, double rw, double rh) => Path()
      ..moveTo(c.dx - rw, c.dy + rh * .4)
      ..quadraticBezierTo(c.dx, c.dy - rh * 1.3, c.dx + rw, c.dy + rh * .4);
    Path chevron(Offset c, double rw, double rh, bool left) => Path()
      ..moveTo(c.dx + (left ? -rw : rw), c.dy - rh)
      ..lineTo(c.dx + (left ? rw * .7 : -rw * .7), c.dy)
      ..lineTo(c.dx + (left ? -rw : rw), c.dy + rh);

    // ---- eyes
    switch (emotion) {
      case 'excited':
      case 'laughing':
        both(chevron(l, er * .8, er * .75, true));
        both(chevron(r, er * .8, er * .75, false));
        break;
      case 'calm':
      case 'proud':
        both(arcUp(l, er * .95, er * .6));
        both(arcUp(r, er * .95, er * .6));
        break;
      case 'wink':
        both(arcUp(l, er * .95, er * .6));
        dot(r, er * .62, er * .78);
        break;
      case 'surprised':
        dot(l, er * .8, er * .95);
        dot(r, er * .8, er * .95);
        break;
      case 'curious':
        dot(l, er * .62, er * .78);
        dot(r, er * .78, er * .92);
        break;
      case 'empathetic':
        both(Path()
          ..moveTo(l.dx - er * .9, l.dy - er * .1)
          ..quadraticBezierTo(l.dx, l.dy + er * .7, l.dx + er * .9, l.dy - er * .1));
        both(Path()
          ..moveTo(r.dx - er * .9, r.dy - er * .1)
          ..quadraticBezierTo(r.dx, r.dy + er * .7, r.dx + er * .9, r.dy - er * .1));
        break;
      case 'happy':
        if (blink > 0) {
          dot(l, er * .62, er * .78);
          dot(r, er * .62, er * .78);
        } else {
          both(arcUp(l, er * .95, er * .65));
          both(arcUp(r, er * .95, er * .65));
        }
        break;
      default: // thinking, listening, neutral
        dot(l, er * .62, er * .78);
        dot(r, er * .62, er * .78);
    }

    // ---- mouth
    final m = Offset(w / 2 + lk.dx * w * .2, cy + h * .28);
    final mw = w * .085;
    if (talk > .02) {
      final open = h * (.04 + .16 * talk.clamp(0, 1));
      final rect = Rect.fromCenter(center: m, width: mw * (1.7 - talk * .3), height: open);
      canvas.drawRRect(RRect.fromRectAndRadius(rect.inflate(stroke * .3), Radius.circular(open)), fillGlow);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(open)), fill);
      return;
    }
    switch (emotion) {
      case 'excited':
      case 'laughing':
        final p = Path()
          ..moveTo(m.dx - mw * 1.1, m.dy - h * .04)
          ..quadraticBezierTo(m.dx, m.dy + h * .22, m.dx + mw * 1.1, m.dy - h * .04)
          ..close();
        canvas.drawPath(p, fillGlow);
        canvas.drawPath(p, fill);
        canvas.drawPath(
            Path()
              ..moveTo(m.dx - mw * .55, m.dy + h * .08)
              ..quadraticBezierTo(m.dx, m.dy + h * .02, m.dx + mw * .55, m.dy + h * .08)
              ..quadraticBezierTo(m.dx, m.dy + h * .15, m.dx - mw * .55, m.dy + h * .08),
            Paint()..color = const Color(0xFFFF8A80));
        break;
      case 'surprised':
      case 'curious':
        final rr = emotion == 'surprised' ? h * .075 : h * .05;
        canvas.drawCircle(m, rr * 1.3, fillGlow);
        canvas.drawCircle(m, rr, fill);
        canvas.drawCircle(m, rr * .55, Paint()..color = Colors.black);
        break;
      case 'thinking':
        both(Path()
          ..moveTo(m.dx - mw * .8, m.dy + h * .02)
          ..lineTo(m.dx + mw * .6, m.dy - h * .015));
        break;
      case 'empathetic':
        both(Path()
          ..moveTo(m.dx - mw * .7, m.dy + h * .03)
          ..quadraticBezierTo(m.dx, m.dy - h * .02, m.dx + mw * .7, m.dy + h * .03));
        break;
      default:
        both(Path()
          ..moveTo(m.dx - mw, m.dy - h * .02)
          ..quadraticBezierTo(m.dx, m.dy + h * .1, m.dx + mw, m.dy - h * .02));
    }
  }

  @override
  bool shouldRepaint(covariant _Face o) => true;
}
