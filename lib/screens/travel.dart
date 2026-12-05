import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'premium.dart';
import 'trips.dart';

String tripLine(Map t) => t['kind'] == 'hotel'
    ? '${t['city']} · ${t['checkin']} → ${t['checkout']} · ${t['guests']} guest${t['guests'] == 1 ? '' : 's'}'
    : '${t['fromName'] ?? t['from']} → ${t['toName'] ?? t['to']} · ${t['depart']}${t['return'] != null ? ' ↺ ${t['return']}' : ''} · ${(t['adults'] ?? 1) + (t['children'] ?? 0) + (t['infants'] ?? 0)} traveller${((t['adults'] ?? 1) + (t['children'] ?? 0) + (t['infants'] ?? 0)) == 1 ? '' : 's'}';

String money(num v, String c) {
  try {
    return NumberFormat.simpleCurrency(name: c).format(v);
  } catch (_) {
    return '$c ${v.toStringAsFixed(2)}';
  }
}

/// Shown while the booking partner is not connected yet: the trip is saved, nothing is faked.
class TravelSoonCard extends StatelessWidget {
  final Map trip;
  const TravelSoonCard({super.key, required this.trip});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(24), border: Border.all(color: Zc.lime.withValues(alpha: .4))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(trip['kind'] == 'hotel' ? Icons.hotel_rounded : Icons.flight_takeoff_rounded, color: Zc.lime),
            const SizedBox(width: 8),
            Text('Trip saved 💚', style: display(22, color: Colors.white)),
          ]),
          const SizedBox(height: 8),
          Text(tripLine(trip), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text("Live booking opens very soon in ZuaLingo. I've saved this trip and I'll ping you the moment you can book it, with real prices.", style: TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 12),
          Pill('See My Trips', height: 44, color: Colors.white, textColor: Colors.black, onTap: () => Navigator.of(context).push(fade(const TripsScreen()))),
        ]),
      );
}

/// Flight or hotel options returned by the booking partner, right inside the chat.
class OffersCard extends StatelessWidget {
  final String kind, set;
  final Map trip;
  final List<Map> offers;
  final ValueChanged<String> onBooked;
  const OffersCard({super.key, required this.kind, required this.set, required this.trip, required this.offers, required this.onBooked});

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(24)),
        child: const Text('No seats for those dates 😕 Want me to try a day earlier or later?', style: TextStyle(color: Colors.white)),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 8), child: Text(tripLine(trip), style: const TextStyle(color: Colors.white60, fontSize: 12.5))),
      SizedBox(
        height: kind == 'hotel' ? 280 : 210,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: offers.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => kind == 'hotel' ? _hotel(context, offers[i]) : _flight(context, offers[i]),
        ),
      ),
    ]);
  }

  Future<void> _pick(BuildContext context, Map offer) async {
    final ref = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TravellersSheet(kind: kind, set: set, trip: trip, offer: offer),
    );
    if (ref != null) onBooked(ref);
  }

  Widget _flight(BuildContext context, Map o) => Press(
        onTap: () => _pick(context, o),
        child: Container(
          width: 270,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (o['logo'] != null) ClipRRect(borderRadius: BorderRadius.circular(8), child: NetImg(o['logo'], width: 28, height: 28)) else const Icon(Icons.flight_rounded, color: Zc.green),
              const SizedBox(width: 8),
              Expanded(child: Text('${o['airline'] ?? ''} ${o['flightNo'] ?? ''}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            ]),
            const Spacer(),
            Row(children: [
              Text(_time(o['depart']), style: display(28, color: Colors.black)),
              Expanded(
                child: Column(children: [
                  Text(o['duration'] ?? '', style: const TextStyle(color: Colors.black45, fontSize: 11.5)),
                  Row(children: [const Expanded(child: Divider(color: Colors.black26)), Icon(Icons.flight_rounded, size: 16, color: Colors.black.withValues(alpha: .6)), const Expanded(child: Divider(color: Colors.black26))]),
                  Text((o['stops'] ?? 0) == 0 ? 'Direct' : '${o['stops']} stop${o['stops'] == 1 ? '' : 's'}', style: const TextStyle(color: Colors.black45, fontSize: 11.5)),
                ]),
              ),
              Text(_time(o['arrive']), style: display(28, color: Colors.black)),
            ]),
            Row(children: [Text(trip['from'] ?? '', style: const TextStyle(color: Colors.black54)), const Spacer(), Text(trip['to'] ?? '', style: const TextStyle(color: Colors.black54))]),
            const Spacer(),
            Row(children: [
              Expanded(child: Text(money(o['price'] ?? 0, o['currency'] ?? 'USD'), style: const TextStyle(color: Zc.green, fontWeight: FontWeight.w800, fontSize: 20))),
              Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)), child: const Text('Choose', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
            ]),
          ]),
        ),
      );

  Widget _hotel(BuildContext context, Map o) => Press(
        onTap: () => _pick(context, o),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: 240,
            color: Colors.white,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 140, width: 240, child: NetImg(o['photo'])),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 15)),
                  Text('${'★' * ((o['stars'] ?? 0) as num).round()}  ${o['area'] ?? ''}', maxLines: 1, style: const TextStyle(color: Colors.black54, fontSize: 12.5)),
                  const SizedBox(height: 8),
                  Text(money(o['price'] ?? 0, o['currency'] ?? 'USD'), style: const TextStyle(color: Zc.green, fontWeight: FontWeight.w800, fontSize: 18)),
                  Text('${o['nights'] ?? ''} nights · ${o['refundable'] == true ? 'Free cancellation' : 'Non-refundable'}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
                ]),
              ),
            ]),
          ),
        ),
      );

  static String _time(dynamic iso) {
    final d = DateTime.tryParse('${iso ?? ''}');
    return d == null ? '--:--' : DateFormat.Hm().format(d);
  }
}

/// Names as on the passport, a phone number, then payment.
class TravellersSheet extends StatefulWidget {
  final String kind, set;
  final Map trip, offer;
  const TravellersSheet({super.key, required this.kind, required this.set, required this.trip, required this.offer});
  @override
  State<TravellersSheet> createState() => _TravellersSheetState();
}

class _TravellersSheetState extends State<TravellersSheet> {
  late final int n = widget.kind == 'hotel' ? 1 : ((widget.trip['adults'] ?? 1) + (widget.trip['children'] ?? 0) + (widget.trip['infants'] ?? 0));
  late final _first = List.generate(n, (i) => TextEditingController(text: i == 0 ? store.firstName : ''));
  late final _last = List.generate(n, (i) => TextEditingController(text: i == 0 ? ((store.user?['name'] ?? '') as String).split(' ').skip(1).join(' ') : ''));
  late final _dob = List.generate(n, (_) => TextEditingController());
  late final _gender = List.generate(n, (_) => 'x');
  final _phone = TextEditingController();
  bool _busy = false;

  bool get _valid => List.generate(n, (i) => _first[i].text.trim().isNotEmpty && _last[i].text.trim().isNotEmpty && (widget.kind == 'hotel' || RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(_dob[i].text))).every((x) => x) && _phone.text.replaceAll(RegExp(r'[^\d]'), '').length >= 8;

  Future<void> _go() async {
    setState(() => _busy = true);
    try {
      final h = await api.post('/zl/travel/hold', {
        'set': widget.set,
        'offer': widget.offer['id'],
        'phone': _phone.text,
        'travellers': [for (var i = 0; i < n; i++) {'first': _first[i].text.trim(), 'last': _last[i].text.trim(), 'dob': _dob[i].text, 'gender': _gender[i]}],
      });
      if (!mounted) return;
      final paid = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CardPaySheet(booking: h['ref'], title: 'Pay ${money(h['amount'], h['currency'])}', subtitle: tripLine(widget.trip)),
      );
      if (paid == true && mounted) Navigator.pop(context, h['ref']);
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .85,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
          Text(widget.kind == 'hotel' ? 'Who is checking in?' : "Who's flying?", style: display(28, color: p.text)),
          const SizedBox(height: 4),
          Text(widget.kind == 'hotel' ? 'The main guest, as on their ID.' : 'Names exactly as on the passport.', style: TextStyle(color: p.sub)),
          for (var i = 0; i < n; i++) ...[
            const SizedBox(height: 18),
            Text('Traveller ${i + 1}', style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: TextField(controller: _first[i], textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'First name'), onChanged: (_) => setState(() {}))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _last[i], textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Last name'), onChanged: (_) => setState(() {}))),
            ]),
            if (widget.kind == 'flight') ...[
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _dob[i],
                    readOnly: true,
                    decoration: const InputDecoration(hintText: 'Date of birth', suffixIcon: Icon(Icons.calendar_month_rounded)),
                    onTap: () async {
                      final d = await showDatePicker(context: context, firstDate: DateTime(1920), lastDate: DateTime.now(), initialDate: DateTime(1995));
                      if (d != null) setState(() => _dob[i].text = DateFormat('yyyy-MM-dd').format(d));
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'f', label: Text('F')), ButtonSegment(value: 'm', label: Text('M'))],
                  selected: {_gender[i]}.where((g) => g != 'x').toSet(),
                  emptySelectionAllowed: true,
                  onSelectionChanged: (s) => setState(() => _gender[i] = s.isEmpty ? 'x' : s.first),
                ),
              ]),
            ],
          ],
          const SizedBox(height: 18),
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(hintText: 'Phone for travel updates (+234…)'), onChanged: (_) => setState(() {})),
          const SizedBox(height: 22),
          Pill('Continue to payment', busy: _busy, onTap: _valid ? _go : null),
          const SizedBox(height: 10),
          Text("Nuru re-checks the price before you pay. You'll only be charged once the partner confirms.", textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 12.5)),
        ]),
      ),
    );
  }
}
