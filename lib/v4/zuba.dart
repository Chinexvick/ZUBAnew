import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'extras.dart';
import 'icons.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';

// ---------------------------------------------------------------- withdraw ZUBA to a BNB Chain address

Future<void> openWithdraw(BuildContext context) => sheet(context, const _Withdraw());

class _Withdraw extends StatefulWidget {
  const _Withdraw();
  @override
  State<_Withdraw> createState() => _WithdrawState();
}

class _WithdrawState extends State<_Withdraw> {
  final _addr = TextEditingController();
  int _amt = 0;
  bool get _validAddr => RegExp(r'^0x[a-fA-F0-9]{40}$').hasMatch(_addr.text.trim());
  bool get _ok => _validAddr && _amt > 0 && _amt <= app.zuba;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Withdraw ZUBA', style: t(19, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Send your ZUBA to your own wallet on BNB Smart Chain.', style: t(13, c: Z.muted)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Z.mintSoft, borderRadius: Z.r16),
            child: Row(children: [
              const ZIcon('spark', size: 18, color: Z.forest),
              const SizedBox(width: 8),
              Text('Available', style: t(13, c: Z.slate)),
              const Spacer(),
              Text('${app.zuba} ZUBA', style: t(15, w: FontWeight.w800, c: Z.forest)),
            ]),
          ),
          const SizedBox(height: 16),
          Text('BNB receiving address (BEP-20)', style: t(13, w: FontWeight.w600, c: Z.slate)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(left: 14, right: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: _addr.text.isEmpty || _validAddr ? Z.border : Z.coral, width: 1.3)),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _addr,
                  onChanged: (_) => setState(() {}),
                  style: t(14, w: FontWeight.w600),
                  decoration: InputDecoration(border: InputBorder.none, hintText: '0x…', hintStyle: t(14, c: Z.muted)),
                ),
              ),
              Tap(
                onTap: () async {
                  final d = await Clipboard.getData('text/plain');
                  if (d?.text != null) setState(() => _addr.text = d!.text!.trim());
                },
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Z.mintSoft, borderRadius: BorderRadius.circular(20)), child: Text('Paste', style: t(12.5, w: FontWeight.w700, c: Z.forest))),
              ),
            ]),
          ),
          if (_addr.text.isNotEmpty && !_validAddr) Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text('That doesn’t look like a BNB Smart Chain address', style: t(12, c: Z.coral))),
          const SizedBox(height: 16),
          Text('Amount', style: t(13, w: FontWeight.w600, c: Z.slate)),
          const SizedBox(height: 8),
          Row(children: [
            for (final p in [.25, .5, 1.0])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ZChip(p == 1 ? 'All' : '${(p * 100).round()}%', on: _amt == (app.zuba * p).floor(), onTap: () => setState(() => _amt = (app.zuba * p).floor())),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text('Network', style: t(12.5, c: Z.muted)),
            const Spacer(),
            Text('BNB Smart Chain', style: t(12.5, w: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            Text('You’ll receive', style: t(12.5, c: Z.muted)),
            const Spacer(),
            Text('$_amt ZUBA', style: t(12.5, w: FontWeight.w700)),
          ]),
          const SizedBox(height: 18),
          ZButton(_amt == 0 ? 'Choose an amount' : 'Withdraw $_amt ZUBA', onTap: _ok
              ? () {
                  app.set(() => app.zuba -= _amt);
                  Navigator.pop(context);
                  toast(context, '$_amt ZUBA is on its way to your wallet', icon: 'send');
                }
              : null),
          const SizedBox(height: 8),
          Center(child: Text('Double-check the address. Blockchain transfers can’t be reversed.', textAlign: TextAlign.center, style: t(11.5, c: Z.muted))),
        ]),
      );
}

// ---------------------------------------------------------------- buy ZUBA (for sending gifts)

const zubaPacks = [(100, '₦1,000'), (500, '₦4,500'), (1000, '₦8,500'), (5000, '₦40,000')];

Future<void> openBuyZuba(BuildContext context) => sheet(context, const _BuyZuba());

class _BuyZuba extends StatefulWidget {
  const _BuyZuba();
  @override
  State<_BuyZuba> createState() => _BuyZubaState();
}

class _BuyZubaState extends State<_BuyZuba> {
  int _p = 1;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Get more ZUBA', style: t(19, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Send gifts to the moments that move you.', style: t(13, c: Z.muted)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.7,
            children: [
              for (var i = 0; i < zubaPacks.length; i++)
                Tap(
                  onTap: () => setState(() => _p = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: i == _p ? Z.mintSoft : Colors.white, borderRadius: Z.r16, border: Border.all(color: i == _p ? Z.forest : Z.border, width: i == _p ? 1.8 : 1)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Row(children: [const ZIcon('spark', size: 16, color: Z.forest), const SizedBox(width: 5), Text('${zubaPacks[i].$1} ZUBA', style: t(16, w: FontWeight.w800))]),
                      const SizedBox(height: 4),
                      Text(zubaPacks[i].$2, style: t(13, c: Z.slate, w: FontWeight.w600)),
                    ]),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Z.bg, borderRadius: Z.r16, border: Border.all(color: Z.border)),
            child: Row(children: [
              const ZIcon('wallet', size: 18, color: Z.forest),
              const SizedBox(width: 8),
              Text('Pay from wallet', style: t(13.5, w: FontWeight.w600)),
              const Spacer(),
              Text('₦48,250.00', style: t(13.5, w: FontWeight.w700, c: Z.muted)),
            ]),
          ),
          const SizedBox(height: 18),
          ZButton('Buy ${zubaPacks[_p].$1} ZUBA · ${zubaPacks[_p].$2}', onTap: () {
            app.set(() => app.zuba += zubaPacks[_p].$1);
            Navigator.pop(context);
            toast(context, '${zubaPacks[_p].$1} ZUBA added. Go make someone’s day 💚', icon: 'spark');
          }),
        ]),
      );
}

// ---------------------------------------------------------------- premium

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});
  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  int _plan = 2, _pay = 0;
  static const plans = [('Monthly', '\$4', '/month', ''), ('6 months', '\$16', '/6 months', 'Save 33%'), ('Yearly', '\$30', '/year', 'Best value')];
  @override
  Widget build(BuildContext context) => Page2('Zualingo Premium', bottom: ZButton('Subscribe · ${plans[_plan].$2}${plans[_plan].$3}', icon: 'crown', onTap: () {
        Navigator.pop(context);
        toast(context, 'Welcome to Premium 👑 Every lesson is now open', icon: 'crown');
      }), children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Z.navy, Color(0xFF123A35)]), borderRadius: Z.r24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const ZIcon('crown', size: 30, color: Z.sun, stroke: 2),
              const SizedBox(height: 10),
              Text('Go all in on Africa', style: t(22, w: FontWeight.w800, c: Colors.white)),
              const SizedBox(height: 10),
              for (final f in ['Every lesson and level, unlocked', 'Offline audio for your trips', 'Unlimited talks with Nuru', 'No ads, ever'])
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [const ZIcon('check', size: 16, color: Z.glow, stroke: 2.6), const SizedBox(width: 8), Text(f, style: t(13.5, c: Colors.white.withValues(alpha: .9)))]),
                ),
            ]),
          ),
        ),
        const SectionHead('Choose your plan', action: null),
        for (var i = 0; i < plans.length; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Tap(
              onTap: () => setState(() => _plan = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: i == _plan ? Z.mintSoft : Colors.white, borderRadius: Z.r20, border: Border.all(color: i == _plan ? Z.forest : Z.border, width: i == _plan ? 1.8 : 1)),
                child: Row(children: [
                  Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == _plan ? Z.forest : Z.border, width: i == _plan ? 6 : 1.6))),
                  const SizedBox(width: 12),
                  Expanded(child: Text(plans[i].$1, style: t(15, w: FontWeight.w700))),
                  if (plans[i].$4.isNotEmpty) ...[Tag(plans[i].$4, bg: Z.lime, fg: Z.forest), const SizedBox(width: 8)],
                  Text(plans[i].$2, style: t(17, w: FontWeight.w800)),
                  Text(plans[i].$3, style: t(11.5, c: Z.muted)),
                ]),
              ),
            ),
          ),
        const SectionHead('Your details', action: null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            ZField('Full name', 'Name on the card', icon: 'user', initial: app.name),
            const SizedBox(height: 12),
            ZField('Email', 'Receipt goes here', icon: 'mail', initial: app.email),
            const SizedBox(height: 16),
            Row(children: [
              for (final (i, p) in [('Card', 'doc'), ('Wallet balance', 'wallet')].indexed)
                Padding(padding: const EdgeInsets.only(right: 8), child: ZChip(p.$1, icon: p.$2, on: _pay == i, onTap: () => setState(() => _pay = i))),
            ]),
            const SizedBox(height: 14),
            if (_pay == 0) ...[
              const ZField('Card number', '0000 0000 0000 0000', icon: 'doc', type: TextInputType.number),
              const SizedBox(height: 12),
              const Row(children: [
                Expanded(child: ZField('Expiry', 'MM/YY', type: TextInputType.datetime)),
                SizedBox(width: 12),
                Expanded(child: ZField('CVV', '123', type: TextInputType.number, secret: true)),
              ]),
            ] else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
                child: Row(children: [const ZIcon('wallet', size: 18, color: Z.forest), const SizedBox(width: 8), Text('Naira wallet', style: t(14, w: FontWeight.w600)), const Spacer(), Text('₦48,250.00', style: t(14, w: FontWeight.w700))]),
              ),
            const SizedBox(height: 10),
            Text('Cancel any time from your profile.', style: t(12, c: Z.muted)),
          ]),
        ),
      ]);
}
