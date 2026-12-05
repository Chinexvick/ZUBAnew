import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'shell.dart';

/// ID + liveness check with VoveID. Optional: people can skip and do it later from Settings.
class KycIntro extends StatefulWidget {
  final bool first; // part of sign-up
  const KycIntro({super.key, this.first = false});
  @override
  State<KycIntro> createState() => _KycIntroState();
}

class _KycIntroState extends State<KycIntro> {
  bool _busy = false;
  String _status = store.prefs['kyc'] ?? 'none';

  void _leave() {
    if (widget.first) {
      Navigator.of(context).pushAndRemoveUntil(fade(const Shell()), (_) => false);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      final cam = await Permission.camera.request();
      if (!cam.isGranted) throw ApiError(0, 'Camera access is needed to scan your ID and take a selfie.');
      final r = await api.post('/zl/kyc/start', {});
      if (r['status'] == 'successful') {
        await _set('successful');
        return;
      }
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => _KycWeb(url: r['url'])));
      final c = await api.post('/zl/kyc/check', {});
      await _set(c['status']);
    } catch (e) {
      if (mounted) toast(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _set(String s) async {
    await store.set('kyc', s);
    setState(() => _status = s);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final done = _status == 'successful';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              if (!widget.first) RoundBtn(Icons.arrow_back_ios_new_rounded, size: 40, onTap: _leave),
              const Spacer(),
              if (!done) TextButton(onPressed: _leave, child: Text('Skip', style: TextStyle(color: p.sub, fontWeight: FontWeight.w600, fontSize: 15))),
            ]),
            const Spacer(),
            Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(shape: BoxShape.circle, color: done ? Zc.mint : p.card2),
                child: Icon(done ? Icons.verified_rounded : Icons.badge_outlined, size: 56, color: Zc.green),
              ),
            ),
            const SizedBox(height: 26),
            Headline(done ? "You're verified." : 'Keep ZuaLingo', done ? 'Thank you 💚' : 'safe and real.', size: 36, align: TextAlign.center, color: p.text),
            const SizedBox(height: 12),
            Text(
              done
                  ? 'Your profile now shows a verified badge, so people know they are talking to the real you.'
                  : _status == 'pending' || _status == 'open'
                      ? "We're checking your details. This usually takes a few minutes."
                      : _status == 'review'
                          ? 'We need a closer look at your check. We will let you know soon.'
                          : 'Scan your ID and take a quick selfie. It takes about a minute, and you get a verified badge that helps people trust you.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.sub, height: 1.5, fontSize: 15),
            ),
            const SizedBox(height: 22),
            if (!done)
              for (final row in const [
                [Icons.credit_card_rounded, 'Your ID card, passport or licence'],
                [Icons.face_retouching_natural_rounded, 'A quick live selfie (liveness check)'],
                [Icons.lock_rounded, 'Handled securely by VoveID, never shown publicly'],
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Container(width: 40, height: 40, decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(12)), child: Icon(row[0] as IconData, color: p.dark ? Colors.white : Zc.green, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(row[1] as String, style: TextStyle(color: p.text, fontWeight: FontWeight.w500))),
                  ]),
                ),
            const Spacer(),
            if (done)
              Pill('Continue', onTap: _leave)
            else ...[
              Pill(_status == 'pending' || _status == 'open' ? 'Check again' : 'Verify now', busy: _busy, onTap: _status == 'pending' || _status == 'open' ? () async {
                setState(() => _busy = true);
                try {
                  final c = await api.post('/zl/kyc/check', {});
                  await _set(c['status']);
                } catch (e) {
                  if (context.mounted) toast(context, e);
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              } : _start),
              const SizedBox(height: 10),
              Pill('Skip for now', outline: true, onTap: _leave),
            ],
          ]),
        ),
      ),
    );
  }
}

class _KycWeb extends StatefulWidget {
  final String url;
  const _KycWeb({required this.url});
  @override
  State<_KycWeb> createState() => _KycWebState();
}

class _KycWebState extends State<_KycWeb> {
  late final WebViewController _c;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    _c = WebViewController(onPermissionRequest: (req) => req.grant())
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (v) => setState(() => _progress = v),
        // only VoveID pages may load inside this screen
        onNavigationRequest: (r) => Uri.parse(r.url).host.endsWith('voveid.net') || Uri.parse(r.url).host.endsWith('voveid.com') ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.url));
    final pc = _c.platform;
    if (pc is AndroidWebViewController) pc.setMediaPlaybackRequiresUserGesture(false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify your identity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
        bottom: _progress < 100 ? PreferredSize(preferredSize: const Size.fromHeight(2), child: LinearProgressIndicator(value: _progress / 100, minHeight: 2, color: Zc.leaf)) : null,
      ),
      body: WebViewWidget(controller: _c),
    );
  }
}
