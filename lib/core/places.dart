import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

class Place {
  final String id, name, about, country, cat, history;
  final double? lat, lng;
  final bool photo;
  final int gallery;
  Place.fromJson(Map j)
      : id = j['id'],
        name = j['name'],
        about = j['about'] ?? '',
        country = j['country'] ?? '',
        cat = j['cat'] ?? 'Landmarks',
        history = j['history'] ?? '',
        lat = (j['lat'] as num?)?.toDouble(),
        lng = (j['lng'] as num?)?.toDouble(),
        photo = j['photo'] == true,
        gallery = j['gallery'] ?? 0;

  /// Photos come from Wikimedia Commons (credited in the place page).
  String get image => 'https://afrit-media.vercel.app/p/$id.webp';
  List<String> get images => [if (photo) image, for (var n = 0; n < gallery; n++) 'https://afrit-gallery.vercel.app/g/$id-$n.webp'];
  String get teaser {
    final s = history.split(RegExp(r'(?<=\.)\s+'));
    return s.take(2).join(' ');
  }

  double distanceKm(double la, double lo) {
    if (lat == null) return 1e9;
    const r = 6371.0;
    final dLat = (lat! - la) * pi / 180, dLon = (lng! - lo) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) + cos(la * pi / 180) * cos(lat! * pi / 180) * sin(dLon / 2) * sin(dLon / 2);
    return 2 * r * asin(sqrt(a));
  }
}

class Places {
  static List<Place> all = [];
  static Map<String, Place> byId = {};
  static Future<void> load() async {
    if (all.isNotEmpty) return;
    final raw = await rootBundle.loadString('assets/data/places.json');
    all = (jsonDecode(raw) as List).map((e) => Place.fromJson(e)).toList();
    byId = {for (final p in all) p.id: p};
  }

  static List<String> get countries => (all.map((p) => p.country).where((c) => c.isNotEmpty).toSet().toList()..sort());
  static const cats = ['Nature', 'Wildlife', 'Heritage', 'Cities', 'Landmarks'];

  /// A stable "today's picks" list that changes every day.
  static List<Place> daily(int n, {int salt = 0}) {
    final withPhoto = all.where((p) => p.photo).toList();
    if (withPhoto.isEmpty) return [];
    final day = DateTime.now().millisecondsSinceEpoch ~/ 86400000 + salt;
    final rnd = Random(day);
    final copy = [...withPhoto]..shuffle(rnd);
    return copy.take(n).toList();
  }
}
