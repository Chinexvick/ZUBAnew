import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'auth.dart';
import 'questions.dart';

/// Welcome screen in the Pinterest manner: white page, a slowly drifting wall of real photos, one clear
/// headline, and one red button. Everything after it (what brings you here, language, interests) is one
/// short question per page in [Questions].
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();
  List<Map> _photos = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/public/collage');
      final l = ((r['photos'] as List?) ?? []).cast<Map>();
      if (mounted && l.isNotEmpty) setState(() => _photos = l);
    } catch (_) {}
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  Widget _tile(int i, double w, double h) {
    final p = _photos.isEmpty ? null : _photos[i % _photos.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: w,
          height: h,
          child: p == null
              ? const ColoredBox(color: Color(0xFFF1F1F1))
              : CachedNetworkImage(imageUrl: p['thumb'].toString(), fit: BoxFit.cover, fadeInDuration: const Duration(milliseconds: 400), placeholder: (_, __) => const ColoredBox(color: Color(0xFFF1F1F1)), errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFF1F1F1))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final colW = (size.width - 20 * 2 - 10 * 2) / 3;
    const heights = [150.0, 210.0, 170.0, 190.0, 150.0, 220.0];
    Widget column(int offset, double phase) => AnimatedBuilder(
          animation: _drift,
          builder: (_, __) {
            final dy = ((_drift.value + phase) % 1.0) * 380;
            return Transform.translate(
              offset: Offset(0, -dy),
              child: Column(children: [for (var k = 0; k < 12; k++) _tile(offset + k, colW, heights[(k + offset) % heights.length])]),
            );
          },
        );
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(children: [
        Expanded(
          child: ClipRect(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 12, 20, 0),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: colW, child: OverflowBox(alignment: Alignment.topCenter, maxHeight: 4000, child: column(0, 0))),
                const SizedBox(width: 10),
                SizedBox(width: colW, child: OverflowBox(alignment: Alignment.topCenter, maxHeight: 4000, child: Padding(padding: const EdgeInsets.only(top: 40), child: column(5, .35)))),
                const SizedBox(width: 10),
                SizedBox(width: colW, child: OverflowBox(alignment: Alignment.topCenter, maxHeight: 4000, child: column(9, .7))),
              ]),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(24, 22, 24, MediaQuery.paddingOf(context).bottom + 18),
          decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, -8))]),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/img/logo.png', width: 44),
            const SizedBox(height: 14),
            Text('Welcome to ZuaLingo', textAlign: TextAlign.center, style: display(28, color: Zc.ink)),
            const SizedBox(height: 8),
            const Text('Languages, places, food and people from across Africa, in one place.', textAlign: TextAlign.center, style: TextStyle(color: Zc.muted, fontSize: 15, height: 1.4)),
            const SizedBox(height: 20),
            Pill('Get started', color: Zc.green, textColor: Colors.white, height: 54, onTap: () => Navigator.of(context).push(fade(const Questions()))),
            const SizedBox(height: 6),
            Press(
              onTap: () => Navigator.of(context).push(fade(const AuthScreen(login: true))),
              child: const SizedBox(height: 46, child: Center(child: Text('I already have an account', style: TextStyle(color: Zc.ink, fontWeight: FontWeight.w700, fontSize: 15)))),
            ),
          ]),
        ),
      ]),
    );
  }
}
