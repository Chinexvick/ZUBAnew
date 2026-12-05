import 'dart:convert';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import '../core/api.dart';
import '../core/places.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/nuru_bot.dart';
import 'nuru.dart';
import 'posts.dart';

void openPlace(BuildContext context, Place p) => Navigator.of(context).push(fade(PlaceScreen(place: p)));

class PlaceCard extends StatelessWidget {
  final Place place;
  final double width;
  final double? height;
  const PlaceCard({super.key, required this.place, this.width = 180, this.height});
  @override
  Widget build(BuildContext context) {
    return Press(
      onTap: () => openPlace(context, place),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(fit: StackFit.expand, children: [
            NetImg(place.image),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87], stops: [.45, 1]))),
            Positioned(
              left: 12,
              top: 12,
              child: Glass(radius: 20, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), tint: Colors.black26, child: Text(place.cat, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600))),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(place.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: display(21, italic: true, color: Colors.white)),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.place_rounded, size: 13, color: Colors.white70),
                  const SizedBox(width: 3),
                  Expanded(child: Text(place.country, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The destination page: full-bleed photos, a glass sheet with the story, travellers and "fly here".
class PlaceScreen extends StatefulWidget {
  final Place place;
  const PlaceScreen({super.key, required this.place});
  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  Map? _info;
  bool _beenMe = false;
  int _been = 0, _img = 0;
  bool _more = false;
  bool _nuruShown = false;

  Place get pl => widget.place;

  @override
  void initState() {
    super.initState();
    _load();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted && !_nuruShown) {
        _nuruShown = true;
        _nuruPopup();
      }
    });
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/place?id=${pl.id}');
      if (mounted) {
        setState(() {
          _info = r;
          _been = r['been'] ?? 0;
          _beenMe = r['beenMe'] == true;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleBeen() async {
    setState(() {
      _beenMe = !_beenMe;
      _been += _beenMe ? 1 : -1;
    });
    try {
      final r = await api.post('/zl/been', {'place': pl.id});
      setState(() {
        _beenMe = r['been'];
        _been = r['count'];
      });
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  void _nuruPopup() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      showDragHandle: false,
      builder: (ctx) => NuruTravelPopup(placeName: pl.name, country: pl.country),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final imgs = pl.images.isEmpty ? [pl.image] : pl.images;
    final visitors = (_info?['visitors'] as List?) ?? [];
    final h = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(children: [
        SizedBox(
          height: h * .72,
          child: PageView.builder(
            itemCount: imgs.length,
            onPageChanged: (i) => setState(() => _img = i),
            itemBuilder: (_, i) => i == 0 ? Hero(tag: 'place-${pl.id}', child: NetImg(imgs[i])) : NetImg(imgs[i]),
          ),
        ),
        IgnorePointer(
          child: Container(
            height: h * .3,
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black54, Colors.transparent])),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(children: [
              RoundBtn(Icons.arrow_back_ios_new_rounded, onImage: true, size: 42, onTap: () => Navigator.pop(context)),
              Expanded(child: Text('Explore ${pl.country}', textAlign: TextAlign.center, style: display(22, italic: true, color: Colors.white))),
              RoundBtn(Icons.ios_share_rounded, onImage: true, size: 42, onTap: () => SharePlus.instance.share(ShareParams(text: '${pl.name}, ${pl.country} — discover it on ZuaLingo 🌍\n${pl.teaser}'))),
            ]),
          ),
        ),
        if (imgs.length > 1)
          Positioned(
            top: h * .44,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < imgs.length; i++)
                AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3), width: i == _img ? 18 : 6, height: 6, decoration: BoxDecoration(color: i == _img ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(6))),
            ]),
          ),
        DraggableScrollableSheet(
          initialChildSize: .52,
          minChildSize: .5,
          maxChildSize: .92,
          builder: (_, sc) => ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
              child: Container(
            decoration: BoxDecoration(
              color: p.dark ? const Color(0xC71E1E1E) : Colors.white.withValues(alpha: .86),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
              border: Border.all(color: p.dark ? Colors.white12 : Colors.white),
            ),
            child: ListView(controller: sc, padding: const EdgeInsets.fromLTRB(20, 10, 20, 40), children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.dark ? Colors.white24 : p.line, width: 1.5)),
                  child: ClipOval(child: NetImg(pl.images.length > 1 ? pl.images[1] : pl.image, width: 54, height: 54)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(pl.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: display(27, italic: true, color: p.text)),
                    Row(children: [
                      Icon(Icons.place_outlined, size: 14, color: p.sub),
                      const SizedBox(width: 3),
                      Expanded(child: Text([pl.country, pl.about].where((x) => x.isNotEmpty).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.sub, fontSize: 12.5))),
                    ]),
                  ]),
                ),
                const SizedBox(width: 8),
                Icon(Icons.favorite_rounded, color: p.dark ? Colors.white : Zc.danger),
              ]),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$_been visit${_been == 1 ? '' : 's'}', style: display(18, italic: true, color: p.text)),
                  Text('★★★★★', style: TextStyle(color: p.dark ? Colors.white : Zc.gold, letterSpacing: 2)),
                ]),
                Row(children: [
                  Icon(Icons.spa_outlined, color: Zc.gold.withValues(alpha: .9), size: 20),
                  Column(children: [
                    Text(pl.cat, style: TextStyle(color: Zc.gold, fontSize: 12, fontWeight: FontWeight.w700)),
                    Text('Traveller pick', style: display(14, italic: true, color: Zc.gold)),
                  ]),
                  Transform.flip(flipX: true, child: Icon(Icons.spa_outlined, color: Zc.gold.withValues(alpha: .9), size: 20)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${pl.gallery + (pl.photo ? 1 : 0)} photos', style: display(16, italic: true, color: p.text)),
                  Text(pl.country, style: TextStyle(color: p.sub, fontSize: 12)),
                ]),
              ]),
              const SizedBox(height: 16),
              // "Meet your host" from the video becomes the travellers who've been here
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.line)),
                child: Row(children: [
                  SizedBox(
                    width: visitors.isEmpty ? 44 : 30.0 * visitors.take(4).length + 16,
                    height: 44,
                    child: visitors.isEmpty
                        ? Container(decoration: BoxDecoration(color: p.card2, shape: BoxShape.circle), child: const Center(child: Text('🌍', style: TextStyle(fontSize: 20))))
                        : Stack(children: [
                            for (var i = 0; i < visitors.take(4).length; i++)
                              Positioned(left: i * 30.0, child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.card, width: 2)), child: Avatar(visitors[i]['ph'], visitors[i]['n'] ?? '', size: 40))),
                          ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_been == 0 ? 'Be the first to say it' : '$_been ${_been == 1 ? 'person has' : 'people have'} been here', style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                      Text(_beenMe ? "You've been here 💚" : 'Have you been here?', style: TextStyle(color: p.sub, fontSize: 13)),
                    ]),
                  ),
                  Press(
                    onTap: _toggleBeen,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: _beenMe ? Zc.leaf : p.pill, borderRadius: BorderRadius.circular(20)),
                      child: Text(_beenMe ? '✓ Been here' : "I've been here", style: TextStyle(color: _beenMe ? Colors.white : p.onPill, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 150,
                child: Row(children: [
                  Expanded(child: _mapTile(context)),
                  const SizedBox(width: 10),
                  Expanded(child: WeatherTile(place: pl)),
                ]),
              ),
              const SizedBox(height: 12),
              Pill('Go there with Nuru', icon: Icons.flight_takeoff_rounded, onTap: _nuruPopup),
              const SizedBox(height: 22),
              Text('The story', style: display(24, color: p.text)),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                alignment: Alignment.topCenter,
                child: Text(
                  pl.history.isEmpty ? pl.about : pl.history,
                  maxLines: _more ? null : 6,
                  overflow: _more ? null : TextOverflow.fade,
                  style: TextStyle(color: p.text, height: 1.6, fontSize: 15),
                ),
              ),
              if (pl.history.length > 400)
                TextButton(onPressed: () => setState(() => _more = !_more), style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft), child: Text(_more ? 'Show less' : 'Read the full story', style: TextStyle(color: p.dark ? Colors.white : Zc.greenText, fontWeight: FontWeight.w700))),
              const SizedBox(height: 6),
              Text('History from Wikipedia · Photos from Wikimedia Commons (CC licences)', style: TextStyle(color: p.sub, fontSize: 11.5)),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(child: Text('Travellers here', style: display(24, color: p.text))),
                Press(onTap: () => Navigator.of(context).push(fade(NewPostScreen(place: pl))), child: Text('+ Share yours', style: TextStyle(color: p.dark ? Colors.white : Zc.greenText, fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 10),
              PlacePosts(placeId: pl.id),
            ]),
          ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _mapTile(BuildContext context) {
    if (pl.lat == null) return const SizedBox();
    final c = LatLng(pl.lat!, pl.lng!);
    return Press(
      onTap: () => Navigator.of(context).push(fade(MapScreen(focus: pl))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(children: [
          IgnorePointer(
            child: FlutterMap(
              options: MapOptions(initialCenter: c, initialZoom: 9),
              children: [
                TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'app.zualingo.zualingo'),
                MarkerLayer(markers: [Marker(point: c, width: 36, height: 36, child: const Icon(Icons.location_on_rounded, color: Zc.danger, size: 36))]),
              ],
            ),
          ),
          const Positioned(left: 10, top: 10, child: Glass(radius: 14, padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6), tint: Color(0x66000000), child: Text('Explore nearby', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)))),
        ]),
      ),
    );
  }
}

/// Nuru pops up on a place: "Want to see it for real?"
class NuruTravelPopup extends StatelessWidget {
  final String placeName, country;
  const NuruTravelPopup({super.key, required this.placeName, required this.country});
  @override
  Widget build(BuildContext context) {
    void go(String kind) {
      Navigator.pop(context);
      Navigator.of(context).push(fade(NuruScreen(standalone: true, travel: kind, place: placeName, opening: kind == 'flight' ? "I'd love to fly to $placeName in $country!" : 'Help me find a hotel near $placeName, $country')));
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Container(
            color: const Color(0xFF151A15),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const NuruBot(size: 120, emotion: 'excited', aura: false, dark: true),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20), bottomRight: Radius.circular(20), bottomLeft: Radius.circular(4))),
                    child: Text('Ooh, $placeName! 😍 Want to see it for real? I can find you a flight and a cosy place to stay.', style: const TextStyle(color: Colors.white, height: 1.4, fontSize: 15)),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Pill('Flights', icon: Icons.flight_takeoff_rounded, color: Colors.white, textColor: Colors.black, height: 50, onTap: () => go('flight'))),
                const SizedBox(width: 8),
                Expanded(child: Pill('Hotels', icon: Icons.hotel_rounded, color: Zc.lime, textColor: Colors.black, height: 50, onTap: () => go('hotel'))),
              ]),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Maybe later', style: TextStyle(color: Colors.white60))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Map of places with photo pins, like the video's map screen.
class MapScreen extends StatefulWidget {
  final Place? focus;
  const MapScreen({super.key, this.focus});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  double _zoom = 3.2;
  @override
  Widget build(BuildContext context) {
    final f = widget.focus;
    final center = f?.lat != null ? LatLng(f!.lat!, f.lng!) : const LatLng(2, 20);
    final pins = Places.all.where((p) => p.lat != null && p.photo).toList();
    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: center, initialZoom: f != null ? 8 : 3.2, onPositionChanged: (pos, _) => setState(() => _zoom = pos.zoom)),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'app.zualingo.zualingo'),
            MarkerLayer(markers: [
              for (final p in pins)
                if (_zoom > 5 || p == f || pins.indexOf(p) % 6 == 0)
                  Marker(
                    point: LatLng(p.lat!, p.lng!),
                    width: 58,
                    height: 58,
                    child: Press(
                      onTap: () => openPlace(context, p),
                      child: Transform.rotate(
                        angle: (p.id.hashCode % 10 - 5) / 60,
                        child: Container(
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))]),
                          padding: const EdgeInsets.all(3),
                          child: ClipRRect(borderRadius: BorderRadius.circular(9), child: NetImg(p.image)),
                        ),
                      ),
                    ),
                  ),
            ]),
            const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
          ],
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              RoundBtn(Icons.arrow_back_ios_new_rounded, size: 42, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 10),
              Expanded(child: Glass(radius: 30, tint: Colors.white.withValues(alpha: .85), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Text(f == null ? 'Explore Africa' : 'Near ${f.name}', style: display(20, italic: true, color: Colors.black)))),
            ]),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 40,
          child: Column(children: [
            RoundBtn(Icons.add_rounded, onTap: () => _map.move(_map.camera.center, _map.camera.zoom + 1)),
            const SizedBox(height: 8),
            RoundBtn(Icons.remove_rounded, onTap: () => _map.move(_map.camera.center, _map.camera.zoom - 1)),
          ]),
        ),
      ]),
    );
  }
}


/// Temperature and local time at the place, with the sun's path — the video's "Temperature" tile.
class WeatherTile extends StatefulWidget {
  final Place place;
  const WeatherTile({super.key, required this.place});
  @override
  State<WeatherTile> createState() => _WeatherTileState();
}

class _WeatherTileState extends State<WeatherTile> {
  double? _temp;
  int _offset = 0; // seconds from UTC
  bool _haveOffset = false;
  DateTime? _rise, _set;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = widget.place;
    if (p.lat == null) return;
    try {
      final r = await http.get(Uri.parse('https://api.open-meteo.com/v1/forecast?latitude=${p.lat}&longitude=${p.lng}&current=temperature_2m&daily=sunrise,sunset&forecast_days=1&timezone=auto')).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body);
      if (!mounted) return;
      setState(() {
        _temp = (j['current']?['temperature_2m'] as num?)?.toDouble();
        _offset = (j['utc_offset_seconds'] as num?)?.toInt() ?? 0;
        _haveOffset = true;
        _rise = DateTime.tryParse('${j['daily']?['sunrise']?[0]}');
        _set = DateTime.tryParse('${j['daily']?['sunset']?[0]}');
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc().add(Duration(seconds: _haveOffset ? _offset : ((widget.place.lng ?? 0) / 15).round() * 3600));
    final hm = '${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')} ${now.hour < 12 ? 'AM' : 'PM'}';
    double frac = (now.hour * 60 + now.minute - 360) / 720;
    if (_rise != null && _set != null) {
      final m = now.hour * 60 + now.minute, a = _rise!.hour * 60 + _rise!.minute, b = _set!.hour * 60 + _set!.minute;
      frac = (m - a) / max(1, b - a);
    }
    final day = frac >= 0 && frac <= 1;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(fit: StackFit.expand, children: [
        NetImg(widget.place.image),
        Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: .55), Colors.black.withValues(alpha: .25)]))),
        CustomPaint(painter: _SunArc(frac.clamp(0, 1).toDouble(), day)),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(day ? Icons.wb_sunny_rounded : Icons.nightlight_round, color: Colors.white, size: 16), const SizedBox(width: 5), const Text('Temperature', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))]),
            const Spacer(),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(hm, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
              const Spacer(),
              Text(_temp == null ? '--°' : '${_temp!.round()}°', style: display(34, color: Colors.white)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _SunArc extends CustomPainter {
  final double f;
  final bool day;
  _SunArc(this.f, this.day);
  @override
  void paint(Canvas c, Size s) {
    final rect = Rect.fromLTWH(s.width * .12, s.height * .32, s.width * .76, s.height * .7);
    final dash = Paint()..color = Colors.white.withValues(alpha: .55)..style = PaintingStyle.stroke..strokeWidth = 1.2;
    for (var a = pi; a < 2 * pi; a += .14) {
      c.drawArc(rect, a, .07, false, dash);
    }
    final ang = pi + pi * f;
    final pt = Offset(rect.center.dx + rect.width / 2 * cos(ang), rect.center.dy + rect.height / 2 * sin(ang));
    c.drawCircle(pt, 9, Paint()..color = (day ? const Color(0xFFFFE08A) : Colors.white).withValues(alpha: .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.drawCircle(pt, 5, Paint()..color = day ? const Color(0xFFFFF4C2) : Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SunArc o) => o.f != f;
}
