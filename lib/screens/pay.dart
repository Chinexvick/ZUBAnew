import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'premium.dart';
import 'shell.dart';
import 'trips.dart';

IconData _icon(String n) => switch (n) {
      'phone' => ZI.phone,
      'wifi' => ZI.wifi,
      'bulb' => ZI.bulb,
      'tv' => ZI.tv,
      'globe' => ZI.globe,
      'droplet' => ZI.droplet,
      'cap' => ZI.cap,
      _ => ZI.shield,
    };

/// Pay tab: bills on top, trips underneath. Nothing is faked: if a service is not switched on, it says so.
class PayScreen extends StatefulWidget {
  /// Only for screenshots in tests: shows these categories without calling the server.
  final List? preview;
  const PayScreen({super.key, this.preview});
  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  List _cats = [];
  bool _ready = false, _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.preview != null) {
      _cats = widget.preview!;
      _ready = true;
      _loading = false;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/bills');
      if (mounted) setState(() {
        _cats = r['categories'];
        _ready = r['ready'] == true;
      });
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _bill(Map c) => _ready ? Navigator.of(context).push(fade(BillFlow(cat: c))) : toast(context, 'Bill payments are opening soon.');

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final w = (MediaQuery.sizeOf(context).width - 40) / 4;
    Widget tile(IconData i, String label, VoidCallback onTap, {bool dim = false, Color? tint}) => SizedBox(
          width: w,
          child: Press(
            onTap: onTap,
            child: Opacity(
              opacity: dim ? .5 : 1,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 58,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: (tint ?? Zc.leaf).withValues(alpha: p.dark ? .22 : .14), borderRadius: BorderRadius.circular(20)),
                  child: Icon(i, size: 26, color: tint ?? (p.dark ? Zc.lime : Zc.green)),
                ),
                const SizedBox(height: 8),
                Text(label, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(color: p.text, fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.2)),
              ]),
            ),
          ),
        );
    final bills = [for (final c in _cats) tile(_icon(c['icon']), c['name'], () => _bill(c), dim: !_ready)];
    return ListView(padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, navSpace + 20), children: [
      Text('Pay', style: display(32, color: p.text)),
      const SizedBox(height: 16),
      // the one big promise on top, as PalmPay does with its balance card
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF1B7A2C)]),
        ),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_ready ? 'Pay any bill' : 'Bills are opening soon', style: display(22, color: Colors.white)),
            const SizedBox(height: 6),
            Text(_ready ? 'Airtime, data, light, TV and more. Pay with your card in seconds.' : 'Airtime, data, light and TV for Nigerian billers first. More countries after.', style: const TextStyle(color: Colors.white70, height: 1.35, fontSize: 13.5)),
          ])),
          const SizedBox(width: 12),
          Container(width: 56, height: 56, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), shape: BoxShape.circle), child: const Icon(ZI.wallet, color: Colors.white, size: 28)),
        ]),
      ),
      const SizedBox(height: 26),
      Text('Bills', style: display(18, color: p.text)),
      const SizedBox(height: 14),
      if (_loading)
        const Padding(padding: EdgeInsets.symmetric(vertical: 30), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
      else
        Wrap(runSpacing: 18, children: bills),
      const SizedBox(height: 28),
      Text('Travel', style: display(18, color: p.text)),
      const SizedBox(height: 14),
      Wrap(runSpacing: 18, children: [
        tile(ZI.flight, 'Flights', () => Shell.of(context)?.go(2), tint: const Color(0xFF2F80ED)),
        tile(ZI.hotel, 'Stays', () => Shell.of(context)?.go(2), tint: const Color(0xFFF2994A)),
        tile(ZI.route, 'My trips', () => Navigator.of(context).push(fade(const TripsScreen())), tint: const Color(0xFF9B51E0)),
      ]),
    ]);
  }
}

/// One bill, start to finish: who → which plan → who it is for → how much → card.
class BillFlow extends StatefulWidget {
  final Map cat;
  const BillFlow({super.key, required this.cat});
  @override
  State<BillFlow> createState() => _BillFlowState();
}

class _BillFlowState extends State<BillFlow> {
  List _billers = [], _items = [];
  Map? _biller, _item;
  final _cust = TextEditingController(), _amt = TextEditingController();
  String? _name;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _loadBillers();
  }

  Future<void> _loadBillers() async {
    try {
      final r = await api.get('/zl/bills/billers?category=${widget.cat['id']}');
      if (mounted) setState(() => _billers = r['billers']);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pickBiller(Map b) async {
    setState(() {
      _biller = b;
      _busy = true;
      _item = null;
      _name = null;
    });
    try {
      final r = await api.get('/zl/bills/items?biller=${b['code']}');
      _items = r['items'];
      if (_items.length == 1) _pickItem(_items.first);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  void _pickItem(Map i) {
    setState(() {
      _item = i;
      if (i['fixed'] == true) _amt.text = '${(i['amount'] as num).toStringAsFixed(0)}';
    });
  }

  Future<void> _checkAndPay() async {
    final amount = double.tryParse(_amt.text) ?? 0;
    setState(() => _busy = true);
    try {
      final v = await api.post('/zl/bills/validate', {'item': _item!['code'], 'biller': _biller!['code'], 'customer': _cust.text.trim()});
      final who = (v['name'] as String?) ?? '';
      if (who.isNotEmpty) {
        if (!mounted) return;
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Is this right?'),
            content: Text('$who\n₦${amount.toStringAsFixed(0)} for ${_item!['name']}'),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, pay'))],
          ),
        );
        if (go != true) return;
      }
      final q = await api.post('/zl/bills/quote', {'category': widget.cat['id'], 'biller': _biller!['code'], 'item': _item!['code'], 'customer': _cust.text.trim(), 'amount': amount, 'label': '${_biller!['name']}'});
      if (!mounted) return;
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CardPaySheet(booking: q['ref'], title: '₦${amount.toStringAsFixed(0)}', subtitle: '${_biller!['name']}'),
      );
      if (ok == true && mounted) {
        toast(context, 'Payment received. We are completing your bill now.');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final amount = double.tryParse(_amt.text) ?? 0;
    final can = _item != null && _cust.text.trim().length >= 6 && amount >= 50;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
          Row(children: [RoundBtn(ZI.arrow_left, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text(widget.cat['name'], style: display(26, color: p.text))]),
          const SizedBox(height: 22),
          if (_busy && _billers.isEmpty) const Padding(padding: EdgeInsets.only(top: 60), child: Loading()),
          if (_billers.isNotEmpty) ...[
            Text('Who are you paying?', style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final b in _billers) Chip2(b['name'], on: _biller?['code'] == b['code'], onTap: () => _pickBiller(b))]),
          ],
          if (_biller != null && _items.length > 1) ...[
            const SizedBox(height: 22),
            Text('Choose a plan', style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            for (final i in _items.take(30))
              Press(
                onTap: () => _pickItem(i),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: _item?['code'] == i['code'] ? p.card2 : p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: _item?['code'] == i['code'] ? (p.dark ? Zc.lime : Zc.green) : p.line, width: 1.4)),
                  child: Row(children: [
                    Expanded(child: Text(i['name'] ?? '', style: TextStyle(color: p.text, fontWeight: FontWeight.w600))),
                    if (i['fixed'] == true) Text('₦${(i['amount'] as num).toStringAsFixed(0)}', style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ],
          if (_item != null) ...[
            const SizedBox(height: 18),
            TextField(controller: _cust, onChanged: (_) => setState(() {}), keyboardType: TextInputType.text, decoration: InputDecoration(labelText: widget.cat['field'])),
            const SizedBox(height: 12),
            TextField(controller: _amt, onChanged: (_) => setState(() {}), readOnly: _item!['fixed'] == true, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Amount (₦)')),
            const SizedBox(height: 22),
            Pill(can ? 'Pay ₦${amount.toStringAsFixed(0)}' : 'Pay', busy: _busy, onTap: can ? _checkAndPay : null),
            const SizedBox(height: 10),
            Text('Paid by card. Secured by Flutterwave.', textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 12)),
          ],
        ]),
      ),
    );
  }
}
