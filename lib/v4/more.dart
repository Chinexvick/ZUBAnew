import 'package:flutter/material.dart';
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
      child: ListView(padding: EdgeInsets.only(bottom: navRoom + MediaQuery.of(context).padding.bottom), children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 18), child: Row(children: [Expanded(child: Text('Games', style: t(28, w: FontWeight.w800))), const RoundBtn('spark')])),
        game('friends.jpg', 'Word Rush', 'Match 20 words before time runs out', '2 min'),
        game('fruits.jpg', 'Market Haggle', 'Bargain in Swahili, win the best price', 'New'),
        game('drums.jpg', 'Rhythm & Tones', 'Hear the tone, tap the meaning', 'Yorùbá'),
      ]),
    );
  }
}

