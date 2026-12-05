import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// All network calls go to our own server over HTTPS. No third-party key lives in this app:
/// Unsplash, Flutterwave, VoveID, Gemini and the voice providers are reached only by the server.
class ApiError implements Exception {
  final int status;
  final String message;
  ApiError(this.status, this.message);
  @override
  String toString() => message;
}

class Api {
  Api._();
  static final i = Api._();
  static const base = 'https://afrit-api.vercel.app';

  // Tokens live in the Android Keystore (AES-GCM), never in plain preferences.
  final _store = const FlutterSecureStorage(aOptions: AndroidOptions());
  String? _access, _refresh;
  Completer<bool>? _refreshing;
  final _client = http.Client();
  void Function()? onSignedOut;

  Future<void> load() async {
    _access = await _store.read(key: 'a');
    _refresh = await _store.read(key: 'r');
  }

  bool get signedIn => _refresh != null;
  String? get refreshToken => _refresh;

  Future<void> saveTokens(Map t) async {
    _access = t['access'];
    _refresh = t['refresh'];
    await _store.write(key: 'a', value: _access);
    await _store.write(key: 'r', value: _refresh);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    await _store.delete(key: 'a');
    await _store.delete(key: 'r');
  }

  Future<bool> _doRefresh() async {
    if (_refresh == null) return false;
    if (_refreshing != null) return _refreshing!.future;
    final c = _refreshing = Completer<bool>();
    try {
      final r = await _client.post(Uri.parse('$base/auth/refresh'), headers: {'content-type': 'application/json'}, body: jsonEncode({'refresh': _refresh})).timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) {
        await saveTokens((jsonDecode(r.body) as Map)['tokens']);
        c.complete(true);
      } else {
        if (r.statusCode == 401 || r.statusCode == 403) {
          await clear();
          onSignedOut?.call();
        }
        c.complete(false);
      }
    } catch (_) {
      c.complete(false);
    } finally {
      _refreshing = null;
    }
    return c.future;
  }

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, [Map<String, dynamic>? body, Duration timeout = const Duration(seconds: 45)]) => _send('POST', path, body, timeout);
  Future<dynamic> patch(String path, Map<String, dynamic> body) => _send('PATCH', path, body);

  Future<dynamic> _send(String method, String path, [Map<String, dynamic>? body, Duration timeout = const Duration(seconds: 45), bool retried = false]) async {
    final uri = Uri.parse('$base$path');
    final h = {'content-type': 'application/json', if (_access != null) 'authorization': 'Bearer $_access'};
    http.Response r;
    try {
      final req = http.Request(method, uri)..headers.addAll(h);
      if (body != null) req.body = jsonEncode(body);
      r = await http.Response.fromStream(await _client.send(req).timeout(timeout));
    } on SocketException {
      throw ApiError(0, "You're offline. Check your connection and try again.");
    } on TimeoutException {
      throw ApiError(0, 'That took too long. Please try again.');
    } on HandshakeException {
      throw ApiError(0, 'Secure connection failed. Check your network.');
    }
    if (r.statusCode == 401 && !retried && _refresh != null && !path.startsWith('/auth/')) {
      if (await _doRefresh()) return _send(method, path, body, timeout, true);
    }
    dynamic j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      j = {};
    }
    if (r.statusCode >= 400) throw ApiError(r.statusCode, (j is Map ? j['error'] : null) ?? 'Something went wrong. Please try again.');
    return j;
  }
}

final api = Api.i;
