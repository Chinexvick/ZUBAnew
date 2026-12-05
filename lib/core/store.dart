import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api.dart';

/// App-wide state: who is signed in and their preferences.
class Store extends ChangeNotifier {
  Store._();
  static final i = Store._();
  final _s = const FlutterSecureStorage(aOptions: AndroidOptions());

  Map<String, dynamic>? user;
  Map<String, dynamic> prefs = {
    'dark': false,
    'onboarded': false,
    'interests': <String>[],
    'language': 'Yoruba',
    'level': 0,
    'voice': 'amara',
    'nuruLang': 'English',
    'kyc': 'none',
    'notify': true,
    'sounds': true,
    'haptics': true,
  };

  bool get dark => prefs['dark'] == true;
  String get language => (user?['language'] as String?)?.isNotEmpty == true ? user!['language'] : prefs['language'];
  int get level => (user?['level'] as int?) ?? (prefs['level'] as int? ?? 0);
  bool get premium => user?['premium'] == true;
  String get firstName => ((user?['name'] as String?) ?? '').split(' ').first.isNotEmpty ? (user!['name'] as String).split(' ').first : (user?['username'] ?? 'friend');

  Future<void> load() async {
    final raw = await _s.read(key: 'prefs');
    if (raw != null) {
      try {
        prefs.addAll(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    await api.load();
    api.onSignedOut = () {
      user = null;
      notifyListeners();
    };
    if (api.signedIn) {
      try {
        await refreshMe();
      } catch (_) {}
    }
  }

  Future<void> set(String k, dynamic v) async {
    prefs[k] = v;
    notifyListeners();
    await _s.write(key: 'prefs', value: jsonEncode(prefs));
  }

  void setUser(Map u) {
    user = Map<String, dynamic>.from(u);
    notifyListeners();
  }

  Future<void> refreshMe() async {
    final r = await api.get('/me');
    user = Map<String, dynamic>.from(r['user']);
    notifyListeners();
  }

  Future<void> signedIn(Map r) async {
    await api.saveTokens(r['tokens']);
    user = Map<String, dynamic>.from(r['user'] ?? {});
    if (user!.isEmpty) await refreshMe();
    // carry the onboarding answers to the account
    try {
      final patch = <String, dynamic>{};
      if ((user!['language'] ?? '') == '') patch['language'] = prefs['language'];
      if ((user!['level'] ?? 0) == 0 && (prefs['level'] ?? 0) != 0) patch['level'] = prefs['level'];
      if (patch.isNotEmpty) {
        final u = await api.patch('/me', patch);
        if (u is Map && u['user'] != null) user = Map<String, dynamic>.from(u['user']);
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> signOut({bool everywhere = false}) async {
    try {
      await api.post(everywhere ? '/auth/logout-all' : '/auth/logout', {'refresh': api.refreshToken});
    } catch (_) {}
    await api.clear();
    user = null;
    notifyListeners();
  }

  void tap() {
    if (prefs['haptics'] == true) HapticFeedback.selectionClick();
  }
}

final store = Store.i;
