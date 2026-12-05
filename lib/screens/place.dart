import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/places.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'item.dart';

/// A place opens as a story: photo credited to its photographer, history written in our own words.
void openPlace(BuildContext context, Place p) => Navigator.of(context).push(fade(ItemScreen(type: 'place', id: p.id)));

/// Map of Africa with a dot for every place. Tap a dot to read its story.
class MapScreen extends StatefulWidget {
  final Place? focus;
  const MapScreen({super.key, this.focus});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  double _zoom = 3.2;
  Place? _sel;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final f = widget.focus;
    final center = f?.lat != null ? LatLng(f!.lat!, f.lng!) : const LatLng(2, 20);
    final pins = Places.all.where((x) => x.lat != null).toList();
    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: center, initialZoom: f != null ? 8 : 3.2, onTap: (_, __) => setState(() => _sel = null), onPositionChanged: (pos, _) => setState(() => _zoom = pos.zoom)),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'app.zualingo.zualingo'),
            MarkerLayer(markers: [
              for (var i = 0; i < pins.length; i++)
                if (_zoom > 5 || pins[i] == f || i % 6 == 0)
                  Marker(
                    point: LatLng(pins[i].lat!, pins[i].lng!),
                    width: 36,
                    height: 36,
                    child: Press(
                      onTap: () => setState(() => _sel = pins[i]),
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: _sel == pins[i] ? 22 : 15,
                          height: _sel == pins[i] ? 22 : 15,
                          decoration: BoxDecoration(color: Zc.leaf, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)]),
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
              RoundBtn(ZI.chev_left, size: 42, onTap: () => Navigator.pop(context)),
              const SizedBox(width: 10),
              Expanded(child: Glass(radius: 30, tint: Colors.white.withValues(alpha: .85), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Text(f == null ? 'Explore Africa' : 'Near ${f.name}', style: display(18, color: Colors.black)))),
            ]),
          ),
        ),
        Positioned(
          right: 16,
          bottom: _sel == null ? 40 : 150,
          child: Column(children: [
            RoundBtn(ZI.plus, onTap: () => _map.move(_map.camera.center, _map.camera.zoom + 1)),
            const SizedBox(height: 8),
            RoundBtn(ZI.minus, onTap: () => _map.move(_map.camera.center, _map.camera.zoom - 1)),
          ]),
        ),
        if (_sel != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 28,
            child: Press(
              onTap: () => openPlace(context, _sel!),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: p.line), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, 8))]),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_sel!.name, style: display(19, color: p.text)),
                    Text('${_sel!.cat} · ${_sel!.country}', style: TextStyle(color: p.sub)),
                  ])),
                  const Icon(ZI.arrow_right),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
