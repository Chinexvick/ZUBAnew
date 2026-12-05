import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/nuru_bot.dart';
import 'nuru.dart';
import 'travel.dart';

/// My Trips: tickets, live flight status and saved trip plans.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});
  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  Map? _r;
  Object? _err;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/trips');
      setState(() {
        _r = r;
        _err = null;
      });
    } catch (e) {
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final bookings = (_r?['bookings'] as List?) ?? [];
    final saved = (_r?['saved'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(title: Text('My trips', style: display(26, color: p.text))),
      body: _err != null
          ? ErrorView(_err!, _load)
          : _r == null
              ? const Loading()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 40), children: [
                    if (bookings.isEmpty && saved.isEmpty) ...[
                      const SizedBox(height: 30),
                      const Center(child: NuruBot(size: 200, emotion: 'curious')),
                      Text('No trips yet', textAlign: TextAlign.center, style: display(28, color: p.text)),
                      const SizedBox(height: 6),
                      Text('Tell Nuru where you dream of going. It finds the flight and the hotel with you.', textAlign: TextAlign.center, style: TextStyle(color: p.sub)),
                      const SizedBox(height: 18),
                      Pill('Plan a trip with Nuru', icon: Icons.flight_takeoff_rounded, onTap: () => Navigator.of(context).push(fade(const NuruScreen(standalone: true, travel: 'flight', opening: 'Help me plan a trip!')))),
                    ],
                    for (final b in bookings) _ticket(context, b),
                    if (saved.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Text('Saved plans', style: display(24, color: p.text)),
                      const SizedBox(height: 4),
                      Text(_r!['open'] == true ? 'Booking is open: ask Nuru to book these.' : 'Booking opens soon. Nuru will tell you.', style: TextStyle(color: p.sub)),
                      const SizedBox(height: 10),
                      for (final s in saved)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.line)),
                          child: Row(children: [
                            Icon(s['trip']['kind'] == 'hotel' ? Icons.hotel_rounded : Icons.flight_rounded, color: p.dark ? Zc.lime : Zc.green),
                            const SizedBox(width: 12),
                            Expanded(child: Text(tripLine(s['trip']), style: TextStyle(color: p.text, fontWeight: FontWeight.w600))),
                          ]),
                        ),
                    ],
                  ]),
                ),
    );
  }

  Widget _ticket(BuildContext context, Map b) {
    final t = b['trip'] as Map;
    final o = b['offer'] as Map;
    final live = b['live'] as Map?;
    final status = live?['status'] ?? b['status'];
    final color = switch (status) {
      'confirmed' || 'scheduled' || 'landed' => Zc.leaf,
      'delayed' || 'awaiting_payment' || 'paid' => Zc.gold,
      'cancelled' || 'needs_attention' => Zc.danger,
      _ => Zc.leaf,
    };
    return Press(
      onTap: () => Navigator.of(context).push(fade(TripScreen(ref: b['ref']))).then((_) => _load()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 8))]),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: const BoxDecoration(color: Zc.green, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(b['kind'] == 'hotel' ? (o['name'] ?? t['city']) : '${t['from']} → ${t['to']}', style: display(28, color: Colors.white)),
                  Text(b['kind'] == 'hotel' ? '${t['checkin']} → ${t['checkout']}' : '${o['airline'] ?? ''} ${o['flightNo'] ?? ''} · ${t['depart']}', style: const TextStyle(color: Colors.white70)),
                ]),
              ),
              Icon(b['kind'] == 'hotel' ? Icons.hotel_rounded : Icons.flight_takeoff_rounded, color: Colors.white, size: 30),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)), child: Text(_label(status), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5))),
              const Spacer(),
              Text(b['pnr'] ?? b['ref'], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            ]),
          ),
        ]),
      ),
    );
  }

  static String _label(String s) => const {
        'awaiting_payment': 'Waiting for payment',
        'paid': 'Booking…',
        'confirmed': 'Confirmed',
        'needs_attention': 'Our team is on it',
        'scheduled': 'On time',
        'delayed': 'Delayed',
        'boarding': 'Boarding',
        'departed': 'In the air',
        'landed': 'Landed',
        'cancelled': 'Cancelled',
      }[s] ??
      s;
}

class TripScreen extends StatefulWidget {
  final String ref;
  const TripScreen({super.key, required this.ref});
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  Map? _b;
  Object? _err;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/trip?ref=${Uri.encodeComponent(widget.ref)}');
      setState(() => _b = r['booking']);
    } catch (e) {
      setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    if (_err != null) return Scaffold(appBar: AppBar(), body: ErrorView(_err!, _load));
    if (_b == null) return Scaffold(appBar: AppBar(), body: const Loading());
    final t = _b!['trip'] as Map, o = _b!['offer'] as Map, live = _b!['live'] as Map?;
    final steps = _b!['kind'] == 'hotel' ? ['Paid', 'Confirmed', 'Check-in', 'Enjoy!'] : ['Paid', 'Ticketed', 'Check-in', 'Boarding', 'In the air', 'Landed'];
    final at = switch (live?['status'] ?? _b!['status']) { 'awaiting_payment' => -1, 'paid' => 0, 'confirmed' || 'scheduled' || 'delayed' => 1, 'boarding' => 3, 'departed' => 4, 'landed' => 5, _ => 1 };
    return Scaffold(
      appBar: AppBar(title: Text(_b!['kind'] == 'hotel' ? 'Your stay' : 'Your flight', style: display(24, color: p.text))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(_b!['kind'] == 'hotel' ? (o['name'] ?? '') : '${t['fromName']} → ${t['toName']}', style: display(32, color: p.text))),
            NuruBot(size: 90, emotion: live?['status'] == 'delayed' ? 'empathetic' : 'happy', aura: false),
          ]),
          Text('Reference ${_b!['pnr'] ?? _b!['ref']}', style: TextStyle(color: p.sub, letterSpacing: 1)),
          if (live?['note'] != null || live?['gate'] != null)
            Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(18)),
              child: Text([if (live?['gate'] != null) 'Gate ${live!['gate']}', if (live?['terminal'] != null) 'Terminal ${live!['terminal']}', if (live?['departEst'] != null) 'Departs ${live!['departEst']}', if (live?['note'] != null) live!['note']].join(' · '), style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 20),
          for (var i = 0; i < steps.length; i++)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Column(children: [
                Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, color: i <= at ? Zc.leaf : p.card2, border: Border.all(color: i <= at ? Zc.leaf : p.line)), child: i <= at ? const Icon(Icons.check, size: 14, color: Colors.white) : null),
                if (i < steps.length - 1) Container(width: 2, height: 34, color: i < at ? Zc.leaf : p.line),
              ]),
              const SizedBox(width: 12),
              Padding(padding: const EdgeInsets.only(top: 1), child: Text(steps[i], style: TextStyle(color: i <= at ? p.text : p.sub, fontWeight: i == at ? FontWeight.w700 : FontWeight.w500))),
            ]),
          const SizedBox(height: 20),
          for (final row in [
            if (_b!['kind'] == 'flight') ['Flight', '${o['airline'] ?? ''} ${o['flightNo'] ?? ''}'],
            if (_b!['kind'] == 'flight') ['Departs', '${o['depart'] ?? t['depart']}'],
            if (_b!['kind'] == 'flight') ['Arrives', '${o['arrive'] ?? ''}'],
            if (_b!['kind'] == 'hotel') ['Dates', '${t['checkin']} → ${t['checkout']}'],
            ['Travellers', (_b!['travellers'] as List).map((x) => '${x['first']} ${x['last']}').join(', ')],
            ['Paid', money(_b!['amount'], _b!['currency'])],
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [SizedBox(width: 100, child: Text(row[0], style: TextStyle(color: p.sub))), Expanded(child: Text(row[1], style: TextStyle(color: p.text, fontWeight: FontWeight.w600)))]),
            ),
          const SizedBox(height: 16),
          Text('Your printable itinerary was emailed to you.', style: TextStyle(color: p.sub)),
        ]),
      ),
    );
  }
}
