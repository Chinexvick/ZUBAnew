import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../ui/zi.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/api.dart';
import '../core/langs.dart';
import '../core/places.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/nuru_bot.dart';
import 'onboarding.dart';

class _Page extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Page(this.title, this.children);
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, style: display(26, color: context.p.text))),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 6, 20, 40), children: children),
      );
}

Future<void> _patch(BuildContext context, Map<String, dynamic> body, {String? ok}) async {
  try {
    final r = await api.patch('/me', body);
    store.setUser(r['user']);
    if (ok != null && context.mounted) toast(context, ok);
  } catch (e) {
    if (context.mounted) toast(context, e);
  }
}

class EditProfile extends StatefulWidget {
  const EditProfile({super.key});
  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final _name = TextEditingController(text: store.user?['name'] ?? '');
  final _bio = TextEditingController(text: store.user?['bio'] ?? '');
  String _home = store.user?['homeCountry'] ?? '';
  bool _busy = false;

  Future<void> _photo() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (x == null) return;
    setState(() => _busy = true);
    try {
      final r = await api.post('/media', {'data': base64Encode(await x.readAsBytes()), 'kind': 'image'}, const Duration(seconds: 60));
      if (mounted) await _patch(context, {'photo': r['url']}, ok: 'Photo updated');
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _Page('Edit profile', [
        Center(
          child: Press(
            onTap: _photo,
            child: Stack(children: [
              Avatar(store.user?['photo'], store.user?['name'] ?? '', size: 110, ring: true),
              Positioned(right: 0, bottom: 0, child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: p.pill, shape: BoxShape.circle), child: _busy ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.onPill)) : Icon(ZI.camera, size: 16, color: p.onPill))),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Center(child: Text('@${store.user?['username'] ?? ''}', style: TextStyle(color: p.sub))),
        const SizedBox(height: 20),
        TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Your name')),
        const SizedBox(height: 10),
        TextField(controller: _bio, maxLines: 3, maxLength: 300, decoration: const InputDecoration(hintText: 'A little about you')),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _home.isEmpty || !Places.countries.contains(_home) ? null : _home,
          decoration: const InputDecoration(hintText: 'Home country'),
          items: [for (final c in Places.countries) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) => setState(() => _home = v ?? ''),
        ),
        const SizedBox(height: 20),
        Pill('Save', onTap: () => _patch(context, {'name': _name.text.trim(), 'bio': _bio.text.trim(), 'homeCountry': _home}, ok: 'Saved ✓')),
      ]),
    );
  }
}

class LanguageSettings extends StatefulWidget {
  const LanguageSettings({super.key});
  @override
  State<LanguageSettings> createState() => _LanguageSettingsState();
}

class _LanguageSettingsState extends State<LanguageSettings> {
  late String _lang = store.language;
  late int _level = store.level;
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return _Page('Language & level', [
      Text('I am learning', style: TextStyle(color: p.sub)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final l in languages.keys) Chip2(l, on: _lang == l, onTap: () => setState(() => _lang = l))]),
      const SizedBox(height: 22),
      Text('My level', style: TextStyle(color: p.sub)),
      const SizedBox(height: 8),
      for (var i = 0; i < stages.length; i++)
        RadioListTile<int>(contentPadding: EdgeInsets.zero, value: i, groupValue: _level, activeColor: Zc.leaf, onChanged: (v) => setState(() => _level = v!), title: Text(stages[i], style: TextStyle(color: p.text))),
      const SizedBox(height: 16),
      Pill('Save', onTap: () async {
        await store.set('language', _lang);
        await store.set('level', _level);
        if (context.mounted) await _patch(context, {'language': _lang, 'level': _level}, ok: 'Now learning $_lang');
        if (context.mounted) Navigator.pop(context);
      }),
    ]);
  }
}

/// Pick Nuru's voice: African voices first, each sounding like a real person from that place.
class VoiceSettings extends StatefulWidget {
  const VoiceSettings({super.key});
  @override
  State<VoiceSettings> createState() => _VoiceSettingsState();
}

class _VoiceSettingsState extends State<VoiceSettings> {
  List? _voices;
  String? _playing;
  final _player = AudioPlayer();
  @override
  void initState() {
    super.initState();
    api.get('/zl/nuru/voices').then((r) => mounted ? setState(() => _voices = r['voices']) : null).catchError((e) {
      if (mounted) setState(() => _voices = []);
    });
    _player.onPlayerComplete.listen((_) => mounted ? setState(() => _playing = null) : null);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _preview(String id) async {
    setState(() => _playing = id);
    try {
      final r = await api.post('/zl/nuru/preview', {'voice': id}, const Duration(seconds: 50));
      await _player.play(BytesSource(base64Decode(r['audio']), mimeType: r['type']));
    } catch (e) {
      if (mounted) {
        setState(() => _playing = null);
        toast(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final v = _voices ?? [];
    Widget section(String t, Iterable list) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(4, 16, 0, 8), child: Text(t, style: TextStyle(color: p.sub, fontWeight: FontWeight.w700, fontSize: 12.5, letterSpacing: .8))),
          for (final x in list)
            ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final on = store.prefs['voice'] == x['id'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Press(
                    onTap: () => store.set('voice', x['id']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: on ? (p.dark ? Colors.white : Zc.green) : p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: on ? Colors.transparent : p.line)),
                      child: Row(children: [
                        Icon(x['african'] == true ? ZI.leaf : ZI.globe, size: 24, color: on ? (p.dark ? Colors.black : Colors.white) : (p.dark ? Zc.lime : Zc.green)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(x['name'], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: on ? (p.dark ? Colors.black : Colors.white) : p.text)),
                            Text('${x['from']}${(x['native'] as List?)?.isNotEmpty == true ? ' · native ${(x['native'] as List).join(', ')}' : ''}', style: TextStyle(fontSize: 12.5, color: on ? (p.dark ? Colors.black54 : Colors.white70) : p.sub)),
                          ]),
                        ),
                        IconButton(
                          onPressed: () => _preview(x['id']),
                          icon: Icon(_playing == x['id'] ? ZI.graphic_eq : ZI.play_circle, size: 32, color: on ? (p.dark ? Colors.black : Colors.white) : p.text),
                        ),
                      ]),
                    ),
                  ),
                );
              },
            ),
        ]);
    return _Page("Nuru's voice", [
      Center(child: NuruBot(size: 160, emotion: _playing != null ? 'happy' : 'calm', talking: _playing != null)),
      Text('Choose how Nuru sounds. African voices speak with a real local accent.', textAlign: TextAlign.center, style: TextStyle(color: p.sub)),
      if (_voices == null) const Padding(padding: EdgeInsets.all(30), child: Loading()),
      if (v.isNotEmpty) section('AFRICAN VOICES', v.where((x) => x['african'] == true)),
      if (v.isNotEmpty) section('OTHER VOICES', v.where((x) => x['african'] != true)),
    ]);
  }
}

class NotifySettings extends StatelessWidget {
  const NotifySettings({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final topics = ((store.prefs['notifyTopics'] as List?) ?? const ['Learning & Streaks', 'Places & Events', 'Friends & Communities', 'Trips']).cast<String>().toSet();
          return _Page('Notifications', [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: store.prefs['notify'] == true,
              activeTrackColor: Zc.leaf,
              title: const Text('Allow notifications'),
              onChanged: (v) async {
                if (v) {
                  final s = await Permission.notification.request();
                  store.set('notify', s.isGranted);
                } else {
                  store.set('notify', false);
                }
              },
            ),
            for (final t in const ['Learning & Streaks', 'Places & Events', 'Friends & Communities', 'Trips'])
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: topics.contains(t),
                activeTrackColor: Zc.leaf,
                title: Text(t),
                onChanged: (v) => store.set('notifyTopics', (v ? ({...topics, t}) : (topics..remove(t))).toList()),
              ),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: store.prefs['haptics'] == true, activeTrackColor: Zc.leaf, title: const Text('Gentle vibration on taps'), onChanged: (v) => store.set('haptics', v)),
          ]);
        },
      );
}

class PrivacySettings extends StatelessWidget {
  const PrivacySettings({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => _Page('Privacy & security', [
        SwitchListTile(contentPadding: EdgeInsets.zero, value: store.user?['private'] == true, activeTrackColor: Zc.leaf, title: const Text('Private account'), subtitle: const Text('Only friends see your posts'), onChanged: (v) => _patch(context, {'private': v})),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Who can message me'),
          trailing: DropdownButton<String>(
            value: store.user?['dms'] ?? 'everyone',
            underline: const SizedBox(),
            items: const [DropdownMenuItem(value: 'everyone', child: Text('Everyone')), DropdownMenuItem(value: 'friends', child: Text('Friends')), DropdownMenuItem(value: 'nobody', child: Text('No one'))],
            onChanged: (v) => _patch(context, {'dms': v}),
          ),
        ),
        const Divider(height: 30),
        Text('How ZuaLingo protects you', style: display(22, color: p.text)),
        const SizedBox(height: 8),
        for (final t in const [
          'Every connection uses HTTPS (TLS 1.2+). The app refuses plain, unencrypted traffic.',
          'Your sign-in tokens are kept in Android’s hardware-backed Keystore, not in plain storage.',
          'No partner keys live in this app. Payments, ID checks, AI and voices run only on our server.',
          'Your card is encrypted with AES-256-GCM before it leaves our server and is never stored.',
          'Passwords are hashed with scrypt; sessions rotate and end after 7 days without use.',
          'We use 256-bit symmetric keys (AES-256, HMAC-SHA256), which remain strong against quantum attacks.',
        ])
          Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Padding(padding: EdgeInsets.only(right: 10, top: 2), child: Icon(ZI.lock, size: 16)), Expanded(child: Text(t, style: TextStyle(color: p.text, height: 1.4)))])),
        const Divider(height: 30),
        Pill('Sign out of all devices', outline: true, onTap: () async {
          final nav = Navigator.of(context);
          await store.signOut(everywhere: true);
          nav.pushAndRemoveUntil(fade(const Onboarding()), (_) => false);
        }),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () async {
            final c = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete your account?'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('This removes your posts, messages and profile. It cannot be undone.'),
                  const SizedBox(height: 10),
                  TextField(controller: c, obscureText: true, decoration: const InputDecoration(hintText: 'Your password')),
                ]),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(style: FilledButton.styleFrom(backgroundColor: Zc.danger), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))],
              ),
            );
            if (ok != true) return;
            try {
              await api.post('/me/delete', {'password': c.text});
              await store.signOut();
              if (context.mounted) Navigator.of(context).pushAndRemoveUntil(fade(const Onboarding()), (_) => false);
            } catch (e) {
              if (context.mounted) toast(context, e);
            }
          },
          child: const Text('Delete my account', style: TextStyle(color: Zc.danger)),
        ),
      ]),
    );
  }
}

class PointsScreen extends StatefulWidget {
  const PointsScreen({super.key});
  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  Map? _r;
  @override
  void initState() {
    super.initState();
    api.get('/zl/points').then((r) => mounted ? setState(() => _r = r) : null).catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return _Page('Points & gifts', [
      if (_r == null)
        const Loading()
      else ...[
        Center(child: Text('${_r!['balance']}', style: display(72, color: p.text))),
        Center(child: Text('points', style: TextStyle(color: p.sub))),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: (_r!['earnedToday'] / _r!['dayCap']).clamp(0.0, 1.0), minHeight: 8, borderRadius: BorderRadius.circular(8), color: Zc.leaf, backgroundColor: p.card2),
        const SizedBox(height: 6),
        Text('Earned today: ${_r!['earnedToday']} of ${_r!['dayCap']}', style: TextStyle(color: p.sub, fontSize: 12.5)),
        const SizedBox(height: 20),
        Text('Earn points by finishing lessons (+10), quizzes (+5) and the Guess-the-place game (+5). Send them as gifts to travellers who share their visits. Points are ZUBA points.', style: TextStyle(color: p.text, height: 1.5)),
        const SizedBox(height: 20),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final g in (_r!['gifts'] as List))
            Container(width: 96, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.line)), child: Column(children: [Text(g['emoji'], style: const TextStyle(fontSize: 28)), Text(g['name'], style: TextStyle(color: p.text, fontSize: 12)), Text('${g['points']} pts', style: TextStyle(color: p.sub, fontSize: 11))])),
        ]),
      ],
    ]);
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return _Page('Help & about', [
      Center(child: Image.asset('assets/img/logo.png', width: 70)),
      const SizedBox(height: 10),
      Center(child: Text('ZuaLingo', style: display(32, color: p.text))),
      Center(child: Text('Version 1.0 · Powered by ZUBA', style: TextStyle(color: p.sub))),
      const SizedBox(height: 20),
      Text('Learn African languages, discover 700+ places with real history, meet travellers, and let Nuru, the AI that understands Africa, help you plan the trip.', style: TextStyle(color: p.text, height: 1.5)),
      const SizedBox(height: 16),
      Text('Credits', style: display(22, color: p.text)),
      const SizedBox(height: 6),
      Text('Explore photos from Unsplash, credited to each photographer. Place photos from Wikimedia Commons and history from Wikipedia (CC BY-SA). Maps © OpenStreetMap contributors. ID checks by VoveID. Payments by Flutterwave.', style: TextStyle(color: p.sub, height: 1.5)),
      const SizedBox(height: 16),
      Text('Need help? Email info@zubatoken.com', style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
    ]);
  }
}
