import 'package:flutter/material.dart';
import 'art.dart';
import 'icons.dart';
import 'social.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Simple page scaffold with a title bar.
class Page2 extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? trailing, bottom;
  const Page2(this.title, {super.key, required this.children, this.trailing, this.bottom});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Z.bg,
        bottomNavigationBar: bottom == null ? null : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: bottom)),
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            TopTitle(title, trailing: trailing),
            Expanded(child: ListView(padding: const EdgeInsets.only(top: 6, bottom: 40), children: children)),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- search

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});
  @override
  Widget build(BuildContext context) => Page2('Search', children: [
        const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SearchBox('Places, words, people, recipes…')),
        const SectionHead('Try asking', action: null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in ['How to say thank you in Yorùbá', 'Best time for Zanzibar', 'Jollof rice class', 'Kofi Mensah', 'Victoria Falls', 'Swahili numbers']) ZChip(s, icon: 'search'),
          ]),
        ),
        const SectionHead('People to follow', action: null),
        for (final p in people.values.take(5))
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(children: [
              PicAvatar(p.photo, size: 46),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p.name, style: t(14.5, w: FontWeight.w700)), Text('@${p.id} · ${compact(p.followers)} followers', style: t(12, c: Z.muted))])),
              FollowBtn(p.id),
            ]),
          ),
      ]);
}

// ---------------------------------------------------------------- messages

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});
  static const chats = [
    ('nuru', 'Nuru', 'Want to practise your Swahili greetings now? 😊', 'now', 1),
    ('kofi.walks', 'Kofi Mensah', 'Go before 8am, the light is unreal', '9m', 2),
    ('thandi.sa', 'Thandi Nkosi', 'Ngiyabonga for the gift! 💚', '1h', 0),
    ('amina.k', 'Amina Kariuki', 'Karibu Mombasa anytime', '3h', 0),
    ('nia.cooks', 'Nia Adeyemi', 'Use fresh tomatoes, not paste 😅', '1d', 0),
  ];
  @override
  Widget build(BuildContext context) => Page2('Messages', trailing: const RoundBtn('edit'), children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 12), child: SearchBox('Search messages', filter: false)),
        for (final c in chats)
          Tap(
            onTap: () => go(context, ChatScreen(c.$1, c.$2)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(children: [
                c.$1 == 'nuru'
                    ? Container(width: 52, height: 52, decoration: const BoxDecoration(color: Z.navy, shape: BoxShape.circle), alignment: Alignment.center, child: const NuruFace(size: 36))
                    : PicAvatar(personOf(c.$1).photo, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.$2, style: t(15, w: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(c.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(13, c: c.$5 > 0 ? Z.ink : Z.muted, w: c.$5 > 0 ? FontWeight.w600 : FontWeight.w400)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(c.$4, style: t(11.5, c: Z.muted)),
                  const SizedBox(height: 6),
                  if (c.$5 > 0) Container(width: 20, height: 20, decoration: const BoxDecoration(color: Z.leaf, shape: BoxShape.circle), alignment: Alignment.center, child: Text('${c.$5}', style: t(11, w: FontWeight.w800, c: Colors.white))),
                ]),
              ]),
            ),
          ),
      ]);
}

class ChatScreen extends StatefulWidget {
  final String id, name;
  const ChatScreen(this.id, this.name, {super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _c = TextEditingController();
  late final _msgs = <(bool, String)>[
    (false, widget.id == 'nuru' ? 'Habari Amara! Ready for lesson 2? It’s all about names.' : 'Hey! Saw your post 👀'),
    (true, widget.id == 'nuru' ? 'Yes! How do I ask someone’s name?' : 'Thank you! Planning my trip now'),
    (false, widget.id == 'nuru' ? 'Say “Jina lako nani?” — literally “your name is who?” 😄' : 'You will love it. Ask me anything.'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Z.bg,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(children: [
                RoundBtn('back', onTap: () => Navigator.pop(context)),
                const SizedBox(width: 10),
                widget.id == 'nuru' ? Container(width: 40, height: 40, decoration: const BoxDecoration(color: Z.navy, shape: BoxShape.circle), alignment: Alignment.center, child: const NuruFace(size: 28)) : PicAvatar(personOf(widget.id).photo, size: 40),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: t(15, w: FontWeight.w700)), Text('Active now', style: t(11.5, c: Z.leaf, w: FontWeight.w600))])),
                const RoundBtn('phone'),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
                for (final m in _msgs)
                  Align(
                    alignment: m.$1 ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      constraints: const BoxConstraints(maxWidth: 280),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: m.$1 ? Z.forest : Colors.white,
                        border: m.$1 ? null : Border.all(color: Z.border),
                        borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(m.$1 ? 18 : 4), bottomRight: Radius.circular(m.$1 ? 4 : 18)),
                      ),
                      child: Text(m.$2, style: t(14, w: FontWeight.w400, c: m.$1 ? Colors.white : Z.ink, h: 1.4)),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border)),
                    child: TextField(controller: _c, style: t(14), decoration: InputDecoration(border: InputBorder.none, hintText: 'Message…', hintStyle: t(14, c: Z.muted))),
                  ),
                ),
                const SizedBox(width: 8),
                Tap(
                  onTap: () {
                    if (_c.text.trim().isEmpty) return;
                    setState(() => _msgs.add((true, _c.text.trim())));
                    _c.clear();
                  },
                  child: Container(width: 48, height: 48, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('send', size: 20, color: Colors.white)),
                ),
              ]),
            ),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- notifications

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget n(String? photo, String icon, String text, String time, {Color c = Z.forest, Widget? trail}) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              photo != null ? PicAvatar(photo, size: 46) : Container(width: 46, height: 46, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: ZIcon(icon, size: 22, color: c)),
              if (photo != null) Positioned(right: -2, bottom: -2, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)), alignment: Alignment.center, child: ZIcon(icon, size: 10, color: Colors.white, stroke: 2.4))),
            ]),
            const SizedBox(width: 12),
            Expanded(child: Text.rich(TextSpan(style: t(13.5, w: FontWeight.w400, h: 1.4), children: [TextSpan(text: text), TextSpan(text: '  $time', style: t(12, c: Z.muted))]))),
            if (trail != null) ...[const SizedBox(width: 8), trail],
          ]),
        );
    return Page2('Notifications', children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 6), child: Text('Today', style: t(14, w: FontWeight.w700, c: Z.muted))),
      n('m_phone.jpg', 'gift', 'Kofi Mensah sent you a 🥁 Djembe on your Zanzibar moment', '2m', c: const Color(0xFFD38A00)),
      n('attire2.jpg', 'user', 'Thandi Nkosi started following you', '18m', trail: const FollowBtn('thandi.sa')),
      n(null, 'flame', 'Your 12-day streak is safe. One lesson keeps it glowing tonight.', '1h', c: const Color(0xFFF08A24)),
      n('beachattire.jpg', 'heart', 'Amina Kariuki and 214 others loved your moment', '3h', c: Z.coral),
      Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 6), child: Text('This week', style: t(14, w: FontWeight.w700, c: Z.muted))),
      n(null, 'nuru', 'Nuru: “You learned 18 new words this week. Want a quick quiz?”', '2d'),
      n(null, 'bolt', 'Airtime purchase of ₦1,000 was successful', '3d'),
      n('cook1.jpg', 'video', 'Nia Adeyemi posted a new cooking class: Sunday jollof', '4d', c: Z.sky),
    ]);
  }
}

// ---------------------------------------------------------------- verify ID

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  int _doc = 0;
  @override
  Widget build(BuildContext context) => Page2('Verify your ID', bottom: ZButton('Scan my document', icon: 'camera', onTap: () => toast(context, 'Camera opens here once the ID service is connected', icon: 'shield')), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 64, height: 64, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('shield', size: 32, color: Z.forest)),
            const SizedBox(height: 16),
            Text('Show the world it’s really you', style: t(24, w: FontWeight.w800, h: 1.2)),
            const SizedBox(height: 8),
            Text('Verified people get the green badge, can receive gifts as ZUBA and pay bills. It takes about two minutes.', style: t(14, c: Z.slate, w: FontWeight.w400, h: 1.5)),
            const SizedBox(height: 22),
            for (final s in [('1', 'Choose your document', true), ('2', 'Take a quick selfie', false), ('3', 'We check it in minutes', false)])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Container(width: 30, height: 30, decoration: BoxDecoration(color: s.$3 ? Z.forest : Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: Text(s.$1, style: t(13, w: FontWeight.w800, c: s.$3 ? Colors.white : Z.forest))),
                  const SizedBox(width: 12),
                  Text(s.$2, style: t(14.5, w: FontWeight.w600)),
                ]),
              ),
            const SizedBox(height: 10),
            for (var i = 0; i < 3; i++)
              Tap(
                onTap: () => setState(() => _doc = i),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: _doc == i ? Z.mintSoft : Colors.white, borderRadius: Z.r16, border: Border.all(color: _doc == i ? Z.forest : Z.border, width: _doc == i ? 1.6 : 1)),
                  child: Row(children: [
                    ZIcon(['doc', 'user', 'globe'][i], size: 20, color: Z.forest),
                    const SizedBox(width: 12),
                    Expanded(child: Text(['National ID card', 'Driver’s licence', 'International passport'][i], style: t(14.5, w: FontWeight.w600))),
                    if (_doc == i) const ZIcon('check', size: 18, color: Z.forest, stroke: 2.6),
                  ]),
                ),
              ),
          ]),
        ),
      ]);
}

// ---------------------------------------------------------------- flights & hotels

class FlightsScreen extends StatefulWidget {
  const FlightsScreen({super.key});
  @override
  State<FlightsScreen> createState() => _FlightsScreenState();
}

class _FlightsScreenState extends State<FlightsScreen> {
  int _mode = 0, _trip = 0;
  @override
  Widget build(BuildContext context) => Page2('Trips', children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            ZChip('Flights', icon: 'flight', on: _mode == 0, onTap: () => setState(() => _mode = 0)),
            const SizedBox(width: 8),
            ZChip('Hotels', icon: 'hotel', on: _mode == 1, onTap: () => setState(() => _mode = 1)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border)),
            child: Column(children: [
              if (_mode == 0) ...[
                Row(children: [
                  for (final (i, s) in ['Round trip', 'One way'].indexed) Padding(padding: const EdgeInsets.only(right: 8), child: ZChip(s, on: _trip == i, onTap: () => setState(() => _trip = i))),
                ]),
                const SizedBox(height: 14),
                Stack(alignment: Alignment.centerRight, children: [
                  Column(children: [_field('From', 'Lagos (LOS)', 'flight'), const SizedBox(height: 10), _field('To', 'Zanzibar (ZNZ)', 'pin')]),
                  Positioned(right: 18, child: Container(width: 40, height: 40, decoration: BoxDecoration(color: Z.forest, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)), alignment: Alignment.center, child: const ZIcon('swap', size: 18, color: Colors.white, stroke: 2.2))),
                ]),
                const SizedBox(height: 10),
                Row(children: [Expanded(child: _field('Depart', 'Fri, 18 Dec', 'cal')), const SizedBox(width: 10), Expanded(child: _field('Return', 'Fri, 25 Dec', 'cal'))]),
              ] else ...[
                _field('Where', 'Stone Town, Zanzibar', 'pin'),
                const SizedBox(height: 10),
                Row(children: [Expanded(child: _field('Check in', '18 Dec', 'cal')), const SizedBox(width: 10), Expanded(child: _field('Check out', '25 Dec', 'cal'))]),
              ],
              const SizedBox(height: 10),
              _field('Travellers', '1 adult · Economy', 'user'),
              const SizedBox(height: 16),
              ZButton(_mode == 0 ? 'Search flights' : 'Search hotels', icon: 'search', onTap: () => toast(context, 'Live prices arrive when the travel partner is connected', icon: 'flight')),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Z.navy, Color(0xFF123A35)]), borderRadius: Z.r20),
            child: Row(children: [
              const NuruFace(size: 46),
              const SizedBox(width: 12),
              Expanded(child: Text('“Say where and when, I’ll find the flight, the hotel and the words you’ll need.”', style: t(13, c: Colors.white, w: FontWeight.w500, h: 1.4))),
            ]),
          ),
        ),
        const SectionHead('Popular routes'),
        for (final r in [('LOS', 'ZNZ', 'Lagos → Zanzibar', '₦480k', 'zanzibar.jpg'), ('ACC', 'CPT', 'Accra → Cape Town', '\$412', 'capetown.jpg'), ('NBO', 'CAI', 'Nairobi → Cairo', '\$356', 'pyramids.jpg')])
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
              child: Row(children: [
                Photo(r.$5, w: 64, h: 64, radius: Z.r16),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.$3, style: t(14.5, w: FontWeight.w700)), Text('${r.$1} · ${r.$2} · from ${r.$4}', style: t(12, c: Z.muted))])),
                const ZIcon('chev', size: 18, color: Z.forest),
                const SizedBox(width: 6),
              ]),
            ),
          ),
      ]);

  Widget _field(String label, String value, String icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: Z.bg, borderRadius: Z.r16, border: Border.all(color: Z.border)),
        child: Row(children: [
          ZIcon(icon, size: 18, color: Z.forest),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: t(11, c: Z.muted, w: FontWeight.w600)), Text(value, overflow: TextOverflow.ellipsis, style: t(14, w: FontWeight.w700))])),
        ]),
      );
}

// ---------------------------------------------------------------- ask locals

class AskLocalsScreen extends StatelessWidget {
  const AskLocalsScreen({super.key});
  @override
  Widget build(BuildContext context) => Page2('Ask locals', bottom: ZButton('Ask a question', icon: 'chat', onTap: () {}), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Text('Verified locals answer travellers about their home. Kind questions get the best answers.', style: t(13.5, c: Z.slate, w: FontWeight.w400, h: 1.5)),
        ),
        const SectionHead('Locals near your plans', action: null),
        SizedBox(
          height: 150,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
            for (final id in ['amina.k', 'thandi.sa', 'leila.cairo', 'zainab.eats'])
              Container(
                width: 130,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
                child: Column(children: [
                  PicAvatar(personOf(id).photo, size: 52, ring: true),
                  const SizedBox(height: 8),
                  Text(personOf(id).name.split(' ').first, style: t(13.5, w: FontWeight.w700)),
                  Text(personOf(id).from.split(',').first, style: t(11.5, c: Z.muted)),
                  const Spacer(),
                  Text('Ask', style: t(12.5, w: FontWeight.w700, c: Z.leaf)),
                ]),
              ),
          ]),
        ),
        const SectionHead('Recent questions', action: null),
        for (final q in [
          ('Is it safe to swim at Nungwi in December?', 'amina.k', 'Yes! Calm water in December. Watch the tide after 4pm.', 12),
          ('What should I wear to visit a mosque in Cairo?', 'leila.cairo', 'Cover shoulders and knees; women bring a scarf.', 8),
          ('Best suya spot near Kano city?', 'zainab.eats', 'Go to the night market by the old city gate 🔥', 21),
        ])
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.$1, style: t(15, w: FontWeight.w700, h: 1.3)),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PicAvatar(personOf(q.$2).photo, size: 30),
                  const SizedBox(width: 8),
                  Expanded(child: Text(q.$3, style: t(13, c: Z.slate, w: FontWeight.w400, h: 1.4))),
                ]),
                const SizedBox(height: 10),
                Row(children: [const ZIcon('comment', size: 15, color: Z.muted), const SizedBox(width: 4), Text('${q.$4} answers', style: t(12, c: Z.muted))]),
              ]),
            ),
          ),
      ]);
}

// ---------------------------------------------------------------- movies

const films = [
  ('anansi', 'Anansi and the Pot of Wisdom', 'Ghana · Twi', '12 min'),
  ('sundiata', 'Sundiata, the Lion King of Mali', 'Mali · Bambara', '18 min'),
  ('sankara', 'Sankara', 'Burkina Faso · French', '22 min'),
  ('impundulu', 'Impundulu, the Lightning Bird', 'South Africa · isiZulu', '14 min'),
  ('ninki', 'Ninki Nanka', 'The Gambia · Mandinka', '11 min'),
  ('lumumba', 'Lumumba', 'DR Congo · Lingala', '20 min'),
];

class MoviesScreen extends StatelessWidget {
  const MoviesScreen({super.key});
  @override
  Widget build(BuildContext context) => Page2('Movies', children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: Z.r24,
            child: SizedBox(
              height: 210,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset('assets/movies/sundiata.webp', fit: BoxFit.cover, alignment: const Alignment(0, -.3)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B1930), Color(0xE60B1930)], stops: [.35, 1]))),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                    const Tag('Zualingo Original', bg: Z.lime, fg: Z.forest),
                    const SizedBox(height: 8),
                    Text('Sundiata, the Lion King of Mali', style: t(20, w: FontWeight.w800, c: Colors.white)),
                    Text('Watch with subtitles in 7 languages', style: t(12.5, c: Colors.white70)),
                  ]),
                ),
                Positioned(right: 16, bottom: 16, child: Container(width: 50, height: 50, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('play', size: 22, color: Z.forest))),
              ]),
            ),
          ),
        ),
        const SectionHead('Folktales & heroes', action: null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 12,
            childAspectRatio: .58,
            children: [
              for (final f in films)
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: ClipRRect(borderRadius: Z.r20, child: Image.asset('assets/movies/${f.$1}.webp', fit: BoxFit.cover, width: double.infinity))),
                  const SizedBox(height: 8),
                  Text(f.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(13.5, w: FontWeight.w700)),
                  Text('${f.$3} · ${f.$4}', maxLines: 1, overflow: TextOverflow.ellipsis, style: t(11.5, c: Z.muted)),
                ]),
            ],
          ),
        ),
      ]);
}

// ---------------------------------------------------------------- place detail

class PlaceScreen extends StatelessWidget {
  final String img, name, country, lang;
  const PlaceScreen({super.key, required this.img, required this.name, required this.country, required this.lang});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: Z.bg,
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: Row(children: [Expanded(child: ZButton('Plan a trip', icon: 'flight', onTap: () => go(context, const FlightsScreen()))), const SizedBox(width: 10), SizedBox(width: 56, child: ZButton('', outline: true, icon: 'heart', onTap: () => toast(context, 'Saved to your places')))]))),
      body: ListView(padding: EdgeInsets.zero, children: [
        SizedBox(
          height: 340,
          child: Stack(fit: StackFit.expand, children: [
            Image.asset('assets/photos/$img', fit: BoxFit.cover),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000), Color(0xCC0B1930)], stops: [0, .4, 1]))),
            Positioned(left: 16, top: top + 8, child: RoundBtn('back', onTap: () => Navigator.pop(context))),
            Positioned(
              left: 20,
              right: 20,
              bottom: 18,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: t(30, w: FontWeight.w800, c: Colors.white)),
                Row(children: [const ZIcon('pin', size: 14, color: Colors.white70), const SizedBox(width: 4), Text(country, style: t(14, c: Colors.white70))]),
              ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Tag('4.9', icon: 'star', bg: Z.mintSoft),
              const SizedBox(width: 8),
              Tag(lang, icon: 'translate', bg: Z.mintSoft, fg: Z.forest),
              const SizedBox(width: 8),
              const Tag('Best: Jun – Oct', icon: 'cal', bg: Z.mintSoft),
            ]),
            const SizedBox(height: 16),
            Text('People have gathered here for centuries to trade, pray, fall in love and tell stories. Walk slowly. Say hello first. The place opens up to those who do.', style: t(14.5, c: Z.slate, w: FontWeight.w400, h: 1.6)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
              child: Row(children: [
                Container(width: 44, height: 44, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('wave', size: 20, color: Z.forest)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Words for this place', style: t(14.5, w: FontWeight.w700)), Text('8 phrases in $lang, voiced by locals', style: t(12, c: Z.muted))])),
                const ZIcon('chev', size: 18, color: Z.forest),
              ]),
            ),
          ]),
        ),
        if (placeHistory(name, country) case final h?) ...[
          const SectionHead('The story', action: null),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border)),
              child: Column(children: [
                for (final (i, e) in h.indexed)
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SizedBox(
                        width: 22,
                        child: Column(children: [
                          Container(width: 12, height: 12, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(color: i == 0 ? Z.forest : Z.mint, shape: BoxShape.circle, border: Border.all(color: Z.forest, width: 2))),
                          if (i < h.length - 1) Expanded(child: Container(width: 2, color: Z.mint)),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(e.$1, style: t(12, w: FontWeight.w800, c: Z.leaf, ls: .4)),
                            const SizedBox(height: 2),
                            Text(e.$2, style: t(14.5, w: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(e.$3, style: t(13, c: Z.slate, w: FontWeight.w400, h: 1.45)),
                          ]),
                        ),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        ],
        const SectionHead('Moments here'),
        for (final p in posts.take(1)) PostCard(p),
      ]),
    );
  }
}

/// Short, checked history timelines for places (more come from the content team later).
List<(String, String, String)>? placeHistory(String name, String country) {
  final k = '$name $country'.toLowerCase();
  if (k.contains('zanzibar')) {
    return const [
      ('1,000+ YEARS AGO', 'A Swahili trading coast', 'Dhows rode the monsoon winds between Africa, Arabia, Persia and India. Swahili, a language of the coast, grew from these meetings.'),
      ('1840', 'A sultan’s capital', 'Seyyid Said, Sultan of Oman, moved his court to Zanzibar. Cloves and trade made Stone Town one of the richest ports on the Indian Ocean.'),
      ('1873', 'The slave market closes', 'Under pressure, the market was shut. Christ Church Cathedral now stands on its ground, a place of memory.'),
      ('1964', 'Revolution and union', 'Zanzibar joined Tanganyika to form Tanzania.'),
      ('2000', 'World Heritage', 'Stone Town was named a UNESCO World Heritage Site for its living Swahili culture.'),
    ];
  }
  if (k.contains('giza') || k.contains('egypt') && k.contains('pyramid')) {
    return const [
      ('c. 2560 BC', 'Built for Pharaoh Khufu', 'The Great Pyramid rose from about 2.3 million stone blocks, without iron tools or wheels.'),
      ('3,800 YEARS', 'The tallest thing people had made', 'No human-made structure stood taller for close to four thousand years.'),
      ('1979', 'World Heritage', 'Memphis and its necropolis, with the Giza pyramids, were listed by UNESCO.'),
    ];
  }
  return null;
}
