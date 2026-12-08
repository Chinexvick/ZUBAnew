import 'package:flutter/material.dart';
import 'art.dart';
import 'icons.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';
import 'zuba.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});
  @override
  State<BillsScreen> createState() => _BillsState();
}

class _BillsState extends State<BillsScreen> {
  int _cat = 0, _net = 0, _amt = 2;
  bool _show = true;
  static const cats = [
    ('phone', 'Airtime', Z.forest, Z.mintSoft),
    ('wifi', 'Data', Z.sky, Color(0xFFE8F1FC)),
    ('bolt', 'Electricity', Color(0xFFD38A00), Color(0xFFFFF3DC)),
    ('tv', 'Cable TV', Z.coral, Color(0xFFFDECE7)),
    ('drop', 'Water', Color(0xFF1D9BB5), Color(0xFFE3F5F9)),
    ('globe', 'Internet', Color(0xFF6B5BD2), Color(0xFFEEEBFB)),
    ('book', 'Education', Color(0xFF0E7C66), Color(0xFFE1F4EF)),
    ('ball', 'Betting', Z.slate, Color(0xFFEDF0F4)),
  ];
  static const nets = ['MTN', 'Airtel', 'Glo', '9mobile'];
  static const amts = [100, 200, 500, 1000, 2000, 5000];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Z.bg,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
            TopTitle('Pay bills', trailing: const RoundBtn('receipt')),
            Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 0), child: _wallet()),
            const SectionHead('What are you paying for?', action: null),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Wrap(runSpacing: 14, children: [
                for (var i = 0; i < cats.length; i++)
                  FractionallySizedBox(
                    widthFactor: .25,
                    child: Tap(
                      onTap: () => setState(() => _cat = i),
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: cats[i].$4,
                            borderRadius: Z.r20,
                            border: Border.all(color: i == _cat ? cats[i].$3 : Colors.transparent, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: ZIcon(cats[i].$1, size: 25, color: cats[i].$3),
                        ),
                        const SizedBox(height: 7),
                        Text(cats[i].$2, style: t(12, w: i == _cat ? FontWeight.w700 : FontWeight.w500, c: i == _cat ? Z.ink : Z.slate)),
                      ]),
                    ),
                  ),
              ]),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 0), child: _form()),
            const Padding(padding: EdgeInsets.fromLTRB(20, 18, 20, 0), child: _Cashback()),
            const SectionHead('Recent'),
            const _Tx('phone', 'MTN airtime', '0803 *** 4417 · Today, 09:12', '−₦1,000', Z.forest, Z.mintSoft),
            const _Tx('bolt', 'Ikeja Electric prepaid', 'Token 4417 •••• 0921 · Yesterday', '−₦15,000', Color(0xFFD38A00), Color(0xFFFFF3DC)),
            const _Tx('tv', 'DStv Compact', 'Smartcard •••• 7710 · 2 Dec', '−₦15,700', Z.coral, Color(0xFFFDECE7)),
            const _Tx('spark', 'Cashback', 'Lesson streak reward · 1 Dec', '+₦250', Z.leaf, Z.mintSoft),
          ]),
        ),
      );

  Widget _wallet() => ClipRRect(
        borderRadius: Z.r24,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF178032)])),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(right: -60, top: -50, bottom: -50, child: SizedBox(width: 230, child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .08))))),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const ZIcon('wallet', size: 18, color: Z.lime),
                const SizedBox(width: 6),
                Text('Wallet balance', style: t(13, c: Colors.white.withValues(alpha: .85), w: FontWeight.w500)),
                const SizedBox(width: 6),
                GestureDetector(onTap: () => setState(() => _show = !_show), child: const ZIcon('eye', size: 17, color: Colors.white70)),
                const Spacer(),
                const Tag('NGN', bg: Color(0x33FFFFFF), fg: Colors.white),
              ]),
              const SizedBox(height: 10),
              Text(_show ? '₦48,250.00' : '₦ ••••••', style: t(30, w: FontWeight.w800, c: Colors.white, ls: -.8)),
              const SizedBox(height: 4),
              Row(children: [
                Text('${app.zuba} ZUBA points', style: t(12.5, c: Z.lime, w: FontWeight.w600)),
                const SizedBox(width: 8),
                Tap(onTap: () => openBuyZuba(context).then((_) => setState(() {})), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)), child: Text('+ Buy ZUBA', style: t(11, w: FontWeight.w700, c: Colors.white)))),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _walletBtn('plus', 'Add money', true)),
                const SizedBox(width: 10),
                Expanded(child: Tap(onTap: () => openWithdraw(context).then((_) => setState(() {})), child: _walletBtn('send', 'Withdraw', false))),
              ]),
            ]),
          ]),
        ),
      );

  Widget _walletBtn(String icon, String label, bool solid) => Container(
        height: 44,
        decoration: BoxDecoration(
          color: solid ? Colors.white : Colors.white.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(30),
          border: solid ? null : Border.all(color: Colors.white.withValues(alpha: .3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          ZIcon(icon, size: 17, color: solid ? Z.forest : Colors.white, stroke: 2.2),
          const SizedBox(width: 6),
          Text(label, style: t(13.5, w: FontWeight.w700, c: solid ? Z.forest : Colors.white)),
        ]),
      );

  Widget _form() {
    final cat = cats[_cat];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r24, border: Border.all(color: Z.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Buy ${cat.$2.toLowerCase()}', style: t(16, w: FontWeight.w700)),
          const Spacer(),
          Text('Beneficiaries', style: t(12.5, w: FontWeight.w600, c: Z.leaf)),
        ]),
        const SizedBox(height: 14),
        Text('Network', style: t(12, w: FontWeight.w600, c: Z.muted)),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < nets.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < nets.length - 1 ? 8 : 0),
                child: Tap(
                  onTap: () => setState(() => _net = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == _net ? Z.mintSoft : Z.bg,
                      borderRadius: Z.r12,
                      border: Border.all(color: i == _net ? Z.forest : Z.border, width: i == _net ? 1.6 : 1),
                    ),
                    child: Text(nets[i], style: t(13, w: FontWeight.w700, c: i == _net ? Z.forest : Z.slate)),
                  ),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        Text('Phone number', style: t(12, w: FontWeight.w600, c: Z.muted)),
        const SizedBox(height: 8),
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Z.bg, borderRadius: Z.r12, border: Border.all(color: Z.border)),
          child: Row(children: [
            Text('+234', style: t(14, w: FontWeight.w700)),
            Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 12), color: Z.border),
            Expanded(child: Text('803 555 4417', style: t(15, w: FontWeight.w600, ls: .5))),
            const ZIcon('user', size: 19, color: Z.forest),
          ]),
        ),
        const SizedBox(height: 14),
        Text('Amount', style: t(12, w: FontWeight.w600, c: Z.muted)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < amts.length; i++)
            Tap(
              onTap: () => setState(() => _amt = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 92,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == _amt ? Z.forest : Colors.white,
                  borderRadius: Z.r12,
                  border: Border.all(color: i == _amt ? Z.forest : Z.border),
                ),
                child: Text('₦${_fmt(amts[i])}', style: t(14, w: FontWeight.w700, c: i == _amt ? Colors.white : Z.ink)),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        Container(
          height: 52,
          decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Z.forest.withValues(alpha: .3), blurRadius: 16, offset: const Offset(0, 6))]),
          alignment: Alignment.center,
          child: Text('Pay ₦${_fmt(amts[_amt])}', style: t(15, w: FontWeight.w700, c: Colors.white)),
        ),
        const SizedBox(height: 10),
        Center(child: Text('Earn 2% back in ZUBA points', style: t(12, c: Z.muted, w: FontWeight.w500))),
      ]),
    );
  }
}

String _fmt(int n) => n >= 1000 ? '${n ~/ 1000},${(n % 1000).toString().padLeft(3, '0')}' : '$n';

class _Cashback extends StatelessWidget {
  const _Cashback();
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: Z.r20,
        child: Container(
          height: 112,
          color: Z.lime,
          child: Stack(children: [
            const Positioned(right: 0, top: 0, bottom: 0, width: 150, child: Photo('bills.jpg', radius: BorderRadius.zero, align: Alignment(-.1, 0))),
            const Positioned(right: 110, top: 0, bottom: 0, width: 60, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Z.lime, Color(0x00CAFFD2)])))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Learn & earn', style: t(11, w: FontWeight.w800, c: Z.forest, ls: .6)),
                const SizedBox(height: 4),
                SizedBox(width: 175, child: Text('Keep your streak, get bills cashback', style: t(15.5, w: FontWeight.w800, c: Z.navy, h: 1.25))),
              ]),
            ),
          ]),
        ),
      );
}

class _Tx extends StatelessWidget {
  final String icon, title, sub, amt;
  final Color fg, bg;
  const _Tx(this.icon, this.title, this.sub, this.amt, this.fg, this.bg);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
          child: Row(children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, borderRadius: Z.r12), alignment: Alignment.center, child: ZIcon(icon, size: 21, color: fg)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t(14, w: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(sub, style: t(11.5, c: Z.muted, w: FontWeight.w400)),
              ]),
            ),
            Text(amt, style: t(14, w: FontWeight.w800, c: amt.startsWith('+') ? Z.leaf : Z.ink)),
          ]),
        ),
      );
}
