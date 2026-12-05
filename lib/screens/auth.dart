import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../ui/zi.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'kyc.dart';
import 'shell.dart';

/// Create account and sign-in.
class AuthScreen extends StatefulWidget {
  final bool login;
  const AuthScreen({super.key, required this.login});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _login = widget.login;
  final _first = TextEditingController(), _last = TextEditingController(), _user = TextEditingController();
  final _email = TextEditingController(), _pw = TextEditingController(), _pw2 = TextEditingController();
  bool _terms = false, _busy = false, _hide = true;
  String? _err;

  bool get _valid {
    final e = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(e)) return false;
    if (_login) return _pw.text.isNotEmpty;
    return _first.text.trim().isNotEmpty && _user.text.trim().length >= 3 && _pw.text.length >= 8 && _pw.text == _pw2.text && _terms;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      if (_login) {
        final r = await api.post('/auth/login', {'email': _email.text.trim(), 'password': _pw.text});
        if (r['status'] == 'verify') {
          _toVerify();
        } else {
          await store.signedIn(r);
          _done(newUser: false);
        }
      } else {
        await api.post('/auth/signup', {
          'email': _email.text.trim(),
          'password': _pw.text,
          'username': _user.text.trim().replaceAll('@', ''),
          'name': '${_first.text.trim()} ${_last.text.trim()}'.trim(),
          'language': store.prefs['language'],
          'level': store.prefs['level'] ?? 0,
        });
        _toVerify();
      }
    } catch (e) {
      setState(() => _err = e is ApiError ? e.message : 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toVerify() => Navigator.of(context).push(fade(VerifyScreen(email: _email.text.trim(), password: _pw.text)));

  void _done({required bool newUser}) {
    Navigator.of(context).pushAndRemoveUntil(fade(newUser ? const KycIntro(first: true) : const Shell()), (_) => false);
  }

  void _social(String name) => toast(context, '$name sign-in is coming soon. Use your email for now.');

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(22, 8, 22, 28), children: [
          Align(alignment: Alignment.centerLeft, child: RoundBtn(ZI.chev_left, size: 40, onTap: () => Navigator.maybePop(context))),
          const SizedBox(height: 18),
          Center(child: Image.asset('assets/img/logo.png', width: 54)),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Column(key: ValueKey(_login), children: [
              Text(_login ? 'Welcome back' : 'Create your account', textAlign: TextAlign.center, style: display(34, color: p.text)),
              const SizedBox(height: 6),
              Text(_login ? 'Login to continue' : "Let's get to know you better", textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 15)),
            ]),
          ),
          const SizedBox(height: 26),
          if (!_login) ...[
            Row(children: [
              Expanded(child: _field(_first, 'First name', cap: true)),
              const SizedBox(width: 10),
              Expanded(child: _field(_last, 'Last name', cap: true)),
            ]),
            const SizedBox(height: 12),
            _field(_user, 'Username', prefix: '@', formatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')), LengthLimitingTextInputFormatter(24)]),
            const SizedBox(height: 12),
          ],
          _field(_email, 'Email address', type: TextInputType.emailAddress),
          const SizedBox(height: 12),
          _field(_pw, 'Password', secret: true),
          if (!_login) ...[
            const SizedBox(height: 12),
            _field(_pw2, 'Confirm password', secret: true),
            if (_pw.text.isNotEmpty && _pw.text.length < 8) _hint('Use at least 8 characters'),
            if (_pw2.text.isNotEmpty && _pw.text != _pw2.text) _hint("Passwords don't match"),
            const SizedBox(height: 12),
            Press(
              onTap: () => setState(() => _terms = !_terms),
              child: Row(children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: _terms ? p.accent : Colors.transparent, borderRadius: BorderRadius.circular(7), border: Border.all(color: _terms ? p.accent : p.sub, width: 1.5)),
                  child: _terms ? Icon(ZI.check, size: 16, color: p.onAccent) : null,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text('I agree to the Terms of Service and Privacy Policy', style: TextStyle(color: p.sub, fontSize: 13.5))),
              ]),
            ),
          ],
          if (_login)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.of(context).push(fade(ForgotScreen(email: _email.text.trim()))), child: Text('Forgot password?', style: TextStyle(color: p.dark ? Colors.white : Zc.greenText, fontWeight: FontWeight.w600))),
            ),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: Zc.danger, fontWeight: FontWeight.w500))),
          const SizedBox(height: 20),
          Pill(_login ? 'Login' : 'Create account', onTap: _valid ? _submit : null, busy: _busy),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(child: Divider(color: p.line)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('or continue with', style: TextStyle(color: p.sub, fontSize: 13))),
            Expanded(child: Divider(color: p.line)),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _socialBtn('Google', 'G')),
            const SizedBox(width: 10),
            Expanded(child: _socialBtn('Apple', '')),
            const SizedBox(width: 10),
            Expanded(child: _socialBtn('Facebook', 'f')),
          ]),
          const SizedBox(height: 22),
          Center(
            child: Press(
              onTap: () => setState(() {
                _login = !_login;
                _err = null;
              }),
              child: Text.rich(TextSpan(style: TextStyle(color: p.sub), children: [
                TextSpan(text: _login ? "Don't have an account? " : 'Already have an account? '),
                TextSpan(text: _login ? 'Sign up' : 'Login', style: TextStyle(color: p.dark ? Colors.white : Zc.greenText, fontWeight: FontWeight.w700)),
              ])),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _hint(String t) => Padding(padding: const EdgeInsets.only(top: 6, left: 6), child: Text(t, style: const TextStyle(color: Zc.danger, fontSize: 12.5)));

  Widget _socialBtn(String name, String glyph) => Press(
        onTap: () => _social(name),
        child: Container(
          height: 54,
          decoration: BoxDecoration(color: context.p.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: context.p.line)),
          alignment: Alignment.center,
          child: SvgPicture.asset(
            'assets/brand/${name.toLowerCase()}.svg',
            width: 24,
            height: 24,
            semanticsLabel: name,
            colorFilter: name == 'Apple' ? ColorFilter.mode(context.p.text, BlendMode.srcIn) : null,
          ),
        ),
      );

  Widget _field(TextEditingController c, String hint, {bool secret = false, bool cap = false, String? prefix, TextInputType? type, List<TextInputFormatter>? formatters}) => TextField(
        controller: c,
        obscureText: secret && _hide,
        keyboardType: type,
        inputFormatters: formatters,
        autocorrect: false,
        enableSuggestions: !secret,
        textCapitalization: cap ? TextCapitalization.words : TextCapitalization.none,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: hint,
          prefixText: prefix,
          suffixIcon: secret ? IconButton(icon: Icon(_hide ? ZI.eye_off : ZI.eye, size: 20), onPressed: () => setState(() => _hide = !_hide)) : null,
        ),
      );
}

/// The 6-digit email code.
class VerifyScreen extends StatefulWidget {
  final String email, password;
  const VerifyScreen({super.key, required this.email, required this.password});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _c = TextEditingController();
  bool _busy = false;
  String? _err;

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final r = await api.post('/auth/verify', {'email': widget.email, 'code': _c.text});
      await store.signedIn(r);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(fade(const KycIntro(first: true)), (_) => false);
    } catch (e) {
      setState(() => _err = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(22), children: [
          Align(alignment: Alignment.centerLeft, child: RoundBtn(ZI.chev_left, size: 40, onTap: () => Navigator.maybePop(context))),
          const SizedBox(height: 30),
          Center(child: Container(width: 84, height: 84, decoration: BoxDecoration(color: context.p.card2, shape: BoxShape.circle), child: Icon(ZI.shield_check, size: 38, color: context.p.dark ? Zc.lime : Zc.green))),
          const SizedBox(height: 14),
          Text('Check your email', textAlign: TextAlign.center, style: display(34, color: p.text)),
          const SizedBox(height: 8),
          Text('We sent a 6-digit code to\n${widget.email}', textAlign: TextAlign.center, style: TextStyle(color: p.sub, height: 1.4)),
          const SizedBox(height: 28),
          TextField(
            controller: _c,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            style: TextStyle(fontSize: 30, letterSpacing: 14, fontWeight: FontWeight.w700, color: p.text),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) {
              setState(() {});
              if (v.length == 6) _verify();
            },
            decoration: const InputDecoration(counterText: '', hintText: '••••••'),
          ),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: Zc.danger))),
          const SizedBox(height: 22),
          Pill('Verify', onTap: _c.text.length == 6 ? _verify : null, busy: _busy),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () async {
              try {
                await api.post('/auth/resend', {'email': widget.email});
                if (context.mounted) toast(context, 'A new code is on its way');
              } catch (e) {
                if (context.mounted) toast(context, e);
              }
            },
            child: Text('Send a new code', style: TextStyle(color: p.dark ? Colors.white : Zc.greenText, fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}

class ForgotScreen extends StatefulWidget {
  final String email;
  const ForgotScreen({super.key, this.email = ''});
  @override
  State<ForgotScreen> createState() => _ForgotScreenState();
}

class _ForgotScreenState extends State<ForgotScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController(), _pw = TextEditingController();
  bool _sent = false, _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    try {
      if (!_sent) {
        await api.post('/auth/forgot', {'email': _email.text.trim()});
        setState(() => _sent = true);
      } else {
        final r = await api.post('/auth/reset', {'email': _email.text.trim(), 'code': _code.text, 'password': _pw.text});
        await store.signedIn(r);
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(fade(const Shell()), (_) => false);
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
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(22), children: [
          Align(alignment: Alignment.centerLeft, child: RoundBtn(ZI.chev_left, size: 40, onTap: () => Navigator.maybePop(context))),
          const SizedBox(height: 26),
          Text('Reset your password', style: display(34, color: p.text)),
          const SizedBox(height: 8),
          Text(_sent ? 'Enter the code we emailed you and choose a new password.' : "Enter your email and we'll send you a code.", style: TextStyle(color: p.sub)),
          const SizedBox(height: 22),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Email address'), onChanged: (_) => setState(() {})),
          if (_sent) ...[
            const SizedBox(height: 12),
            TextField(controller: _code, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(hintText: '6-digit code', counterText: ''), onChanged: (_) => setState(() {})),
            const SizedBox(height: 12),
            TextField(controller: _pw, obscureText: true, decoration: const InputDecoration(hintText: 'New password (8+ characters)'), onChanged: (_) => setState(() {})),
          ],
          const SizedBox(height: 22),
          Pill(_sent ? 'Save new password' : 'Send code', busy: _busy, onTap: (_email.text.contains('@') && (!_sent || (_code.text.length == 6 && _pw.text.length >= 8))) ? _go : null),
        ]),
      ),
    );
  }
}
