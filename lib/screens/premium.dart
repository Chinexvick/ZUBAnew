import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/nuru_bot.dart';

/// Premium: $4 a month, $16 for 6 months, $30 a year — same as the website.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});
  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  List _plans = const [
    {'id': 'month', 'usd': 4, 'label': 'Monthly', 'days': 30},
    {'id': 'half', 'usd': 16, 'label': '6 months', 'days': 182},
    {'id': 'year', 'usd': 30, 'label': 'Yearly', 'days': 365},
  ];
  String _pick = 'year';
  bool _card = true, _gift = false;
  final _giftTo = TextEditingController();

  @override
  void initState() {
    super.initState();
    api.get('/zl/plans').then((r) {
      if (mounted) setState(() {
        _plans = r['plans'];
        _card = r['card'] == true;
      });
    }).catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final until = store.user?['premiumUntil'];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 30), children: [
          Align(alignment: Alignment.centerLeft, child: RoundBtn(Icons.arrow_back_ios_new_rounded, size: 40, onTap: () => Navigator.pop(context))),
          const Center(child: NuruBot(size: 170, emotion: 'proud')),
          Headline('ZuaLingo', 'Premium 👑', size: 40, align: TextAlign.center, color: p.text),
          const SizedBox(height: 8),
          if (store.premium && until != null)
            Text('Active until ${DateTime.tryParse(until)?.toLocal().toString().split(' ').first ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: Zc.leaf, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final b in const [
            ['📚', 'Every level, from Intermediate to Professional'],
            ['🗣️', 'Talk with Nuru as much as you like'],
            ['🎧', 'Unlimited native pronunciation'],
            ['✈️', 'Priority help when Nuru books your trips'],
            ['💚', 'Support African languages and creators'],
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [Text(b[0], style: const TextStyle(fontSize: 20)), const SizedBox(width: 12), Expanded(child: Text(b[1], style: TextStyle(color: p.text, fontWeight: FontWeight.w500)))]),
            ),
          const SizedBox(height: 16),
          for (final pl in _plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Press(
                onTap: () => setState(() => _pick = pl['id']),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _pick == pl['id'] ? (p.dark ? Colors.white : Zc.green) : p.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _pick == pl['id'] ? Colors.transparent : p.line),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(pl['label'], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: _pick == pl['id'] ? (p.dark ? Colors.black : Colors.white) : p.text)),
                        if (pl['id'] == 'year') Text('Best value: \$2.50 a month', style: TextStyle(color: _pick == pl['id'] ? (p.dark ? Colors.black54 : Colors.white70) : p.sub, fontSize: 12.5)),
                        if (pl['id'] == 'half') Text('\$2.67 a month', style: TextStyle(color: _pick == pl['id'] ? (p.dark ? Colors.black54 : Colors.white70) : p.sub, fontSize: 12.5)),
                      ]),
                    ),
                    Text('\$${pl['usd']}', style: display(30, color: _pick == pl['id'] ? (p.dark ? Colors.black : Colors.white) : p.text)),
                  ]),
                ),
              ),
            ),
          SwitchListTile(contentPadding: EdgeInsets.zero, value: _gift, activeTrackColor: Zc.leaf, onChanged: (v) => setState(() => _gift = v), title: Text('Gift it to a friend', style: TextStyle(color: p.text)), subtitle: Text('Send Premium to any username', style: TextStyle(color: p.sub))),
          if (_gift) TextField(controller: _giftTo, decoration: const InputDecoration(hintText: 'Their username', prefixText: '@')),
          const SizedBox(height: 16),
          Pill(_card ? 'Pay with card' : 'Card payments opening soon', icon: Icons.lock_rounded, onTap: !_card
              ? null
              : () async {
                  final ok = await showModalBottomSheet<bool>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => CardPaySheet(plan: _pick, giftTo: _gift ? _giftTo.text.trim() : null, title: 'Premium · \$${_plans.firstWhere((x) => x['id'] == _pick)['usd']}', subtitle: _gift ? 'Gift for @${_giftTo.text.trim()}' : 'ZuaLingo Premium'),
                  );
                  if (ok == true && context.mounted) {
                    await store.refreshMe();
                    if (context.mounted) toast(context, _gift ? 'Gift sent! 🎁' : 'Welcome to Premium 👑');
                  }
                }),
          const SizedBox(height: 10),
          Text('Secure payment by Flutterwave. Your card is encrypted before it leaves ZuaLingo and is never stored.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 12)),
        ]),
      ),
    );
  }
}

/// Card form + PIN / OTP / 3-D Secure, used for Premium and for trips.
class CardPaySheet extends StatefulWidget {
  final String? plan, booking, giftTo;
  final String title, subtitle;
  const CardPaySheet({super.key, this.plan, this.booking, this.giftTo, required this.title, required this.subtitle});
  @override
  State<CardPaySheet> createState() => _CardPaySheetState();
}

class _CardPaySheetState extends State<CardPaySheet> {
  final _num = TextEditingController(), _exp = TextEditingController(), _cvv = TextEditingController();
  bool _busy = false;
  String? _status;

  bool get _valid => _num.text.replaceAll(' ', '').length >= 13 && RegExp(r'^\d{2}/\d{2}$').hasMatch(_exp.text) && _cvv.text.length >= 3;

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _status = 'Talking to your bank…';
    });
    try {
      final parts = _exp.text.split('/');
      var r = await api.post('/zl/pay/card', {
        if (widget.plan != null) 'plan': widget.plan,
        if (widget.booking != null) 'booking': widget.booking,
        if (widget.giftTo != null && widget.giftTo!.isNotEmpty) 'giftTo': widget.giftTo,
        'number': _num.text.replaceAll(' ', ''),
        'month': parts[0],
        'year': parts[1],
        'cvv': _cvv.text,
      }, const Duration(seconds: 60));
      _num.clear();
      _cvv.clear();
      final charge = r['charge'];
      for (var i = 0; i < 8 && r['status'] != 'paid'; i++) {
        final next = r['next'] as Map?;
        if (r['status'] == 'failed') throw ApiError(400, 'The bank declined this payment. Please try another card.');
        if (next?['type'] == 'pin') {
          final pin = await _ask('Enter your card PIN', secret: true, max: 6);
          if (pin == null) throw ApiError(0, 'Payment cancelled');
          r = await api.post('/zl/pay/authorize', {'charge': charge, 'pin': pin});
        } else if (next?['type'] == 'otp') {
          final otp = await _ask('Enter the code your bank sent you', max: 8);
          if (otp == null) throw ApiError(0, 'Payment cancelled');
          r = await api.post('/zl/pay/authorize', {'charge': charge, 'otp': otp});
        } else if (next?['type'] == 'redirect' && next?['url'] != null) {
          if (!mounted) return;
          await Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => _Secure3D(url: next!['url'])));
          setState(() => _status = 'Confirming your payment…');
          r = await api.post('/zl/pay/verify', {'charge': charge});
        } else {
          setState(() => _status = next?['note'] ?? 'Confirming your payment…');
          await Future.delayed(const Duration(seconds: 3));
          r = await api.post('/zl/pay/verify', {'charge': charge});
        }
      }
      if (r['status'] == 'paid') {
        if (mounted) Navigator.pop(context, true);
      } else {
        throw ApiError(0, "We're still waiting for your bank. We'll let you know as soon as it's confirmed.");
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status = null);
        toast(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _ask(String title, {bool secret = false, int max = 6}) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: c, autofocus: true, obscureText: secret, keyboardType: TextInputType.number, maxLength: max, inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Continue')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.title, style: display(28, color: p.text)),
            Text(widget.subtitle, style: TextStyle(color: p.sub)),
            const SizedBox(height: 18),
            TextField(
              controller: _num,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.creditCardNumber],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(19), _CardFormatter()],
              decoration: const InputDecoration(hintText: 'Card number', prefixIcon: Icon(Icons.credit_card_rounded)),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _exp,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4), _ExpFormatter()],
                  decoration: const InputDecoration(hintText: 'MM/YY'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(controller: _cvv, obscureText: true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)], decoration: const InputDecoration(hintText: 'CVV'), onChanged: (_) => setState(() {})),
              ),
            ]),
            const SizedBox(height: 18),
            if (_status != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_status!, textAlign: TextAlign.center, style: TextStyle(color: p.sub))),
            Pill('Pay securely', icon: Icons.lock_rounded, busy: _busy, onTap: _valid ? _pay : null),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.verified_user_rounded, size: 14, color: p.sub),
              const SizedBox(width: 4),
              Text('Encrypted · Processed by Flutterwave', style: TextStyle(color: p.sub, fontSize: 12)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _CardFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) {
    final d = n.text.replaceAll(' ', '');
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(d[i]);
    }
    return TextEditingValue(text: b.toString(), selection: TextSelection.collapsed(offset: b.length));
  }
}

class _ExpFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) {
    final d = n.text.replaceAll('/', '');
    final t = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

class _Secure3D extends StatefulWidget {
  final String url;
  const _Secure3D({required this.url});
  @override
  State<_Secure3D> createState() => _Secure3DState();
}

class _Secure3DState extends State<_Secure3D> {
  late final WebViewController _c = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) {
      if (r.url.startsWith('https://zualingo.app/paid')) {
        Navigator.pop(context);
        return NavigationDecision.prevent;
      }
      return NavigationDecision.navigate;
    }))
    ..loadRequest(Uri.parse(widget.url));
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Confirm with your bank'), leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context))),
        body: WebViewWidget(controller: _c),
      );
}
