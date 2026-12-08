import 'package:flutter/material.dart';
import 'bills.dart';
import 'icons.dart';
import 'shell.dart';
import 'tokens.dart';
import 'widgets.dart';

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget game(String img, String title, String sub, String tag) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: SizedBox(
            height: 150,
            child: Stack(fit: StackFit.expand, children: [
              Photo(img, radius: Z.r24),
              DecoratedBox(decoration: BoxDecoration(borderRadius: Z.r24, gradient: const LinearGradient(colors: [Color(0xE60B1930), Color(0x110B1930)]))),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Tag(tag, bg: Z.lime, fg: Z.forest),
                  const Spacer(),
                  Text(title, style: t(20, w: FontWeight.w800, c: Colors.white)),
                  Text(sub, style: t(12.5, c: Colors.white70, w: FontWeight.w400)),
                ]),
              ),
            ]),
          ),
        );
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.only(bottom: navRoom), children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 18), child: Row(children: [Expanded(child: Text('Games', style: t(28, w: FontWeight.w800))), const RoundBtn('spark')])),
        game('friends.jpg', 'Word Rush', 'Match 20 words before time runs out', '2 min'),
        game('fruits.jpg', 'Market Haggle', 'Bargain in Swahili, win the best price', 'New'),
        game('drums.jpg', 'Rhythm & Tones', 'Hear the tone, tap the meaning', 'Yorùbá'),
      ]),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget row(String icon, String label, {String? sub, VoidCallback? onTap}) => Tap(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
            child: Row(children: [
              Container(width: 40, height: 40, decoration: const BoxDecoration(color: Z.mintSoft, borderRadius: Z.r12), alignment: Alignment.center, child: ZIcon(icon, size: 20, color: Z.forest)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: t(14.5, w: FontWeight.w700)), if (sub != null) Text(sub, style: t(12, c: Z.muted, w: FontWeight.w400))])),
              const ZIcon('chev', size: 18, color: Z.muted),
            ]),
          ),
        );
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.only(bottom: navRoom), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Row(children: [
            const Photo('avatar.jpg', w: 56, h: 56, radius: BorderRadius.all(Radius.circular(40)), align: Alignment(.1, -.6)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Amara Okafor', style: t(18, w: FontWeight.w800)), Text('Learning Swahili · A0', style: t(12.5, c: Z.muted, w: FontWeight.w400))])),
          ]),
        ),
        row('receipt', 'Pay bills', sub: 'Airtime, data, power, TV', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BillsScreen()))),
        row('wallet', 'Wallet & ZUBA points'),
        row('shield', 'Verify identity', sub: '2 of 3 steps done'),
        row('globe', 'Languages'),
        row('bell', 'Notifications'),
        row('user', 'Account'),
      ]),
    );
  }
}
