import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'art.dart';
import 'icons.dart';
import 'questions.dart';
import 'shell.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';

// ---------------------------------------------------------------- onboarding

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _c = PageController();
  int _i = 0;
  static const slides = [
    ('Speak the language\nof home', 'Yorùbá, Swahili, isiZulu and more, taught by real African voices. One small win a day.', 'LEARN'),
    ('Find your\npeople', 'Share the places that move you. Follow travellers, gift the stories you love, ask locals anything.', 'CONNECT'),
    ('Walk Africa like\nyou belong', 'Places, food, flights and the right words for every moment. Nuru walks with you.', 'EXPLORE'),
  ];

  void _next() {
    if (_i < 2) {
      _c.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignUp()));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          Expanded(
            flex: 70,
            child: Stack(children: [
              PageView(controller: _c, onPageChanged: (i) => setState(() => _i = i), children: const [_Art1(), _Art2(), _Art3()]),
              Positioned(
                left: 20,
                top: MediaQuery.of(context).padding.top + 12,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), borderRadius: BorderRadius.circular(30)),
                  child: Row(children: [
                    Container(width: 24, height: 24, decoration: const BoxDecoration(color: Z.navy, shape: BoxShape.circle), alignment: Alignment.center, child: const NuruFace(size: 16, glow: .4)),
                    const SizedBox(width: 6),
                    Text('Powered by Nuru AI', style: t(11.5, w: FontWeight.w700, c: Z.forest)),
                  ]),
                ),
              ),
              if (_i < 2)
                Positioned(
                  right: 20,
                  top: MediaQuery.of(context).padding.top + 12,
                  child: Tap(onTap: () => _c.animateToPage(2, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(30)), child: Text('Skip', style: t(12.5, w: FontWeight.w700, c: Colors.white)))),
                ),
            ]),
          ),
          Expanded(
            flex: 30,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 22, 26, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Column(key: ValueKey(_i), crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(slides[_i].$3, style: t(11, w: FontWeight.w800, c: Z.leaf, ls: 2)),
                      const SizedBox(height: 8),
                      Text(slides[_i].$1, style: t(29, w: FontWeight.w800, c: Z.navy, h: 1.12, ls: -.8)),
                      const SizedBox(height: 10),
                      Text(slides[_i].$2, style: t(14.5, c: Z.slate, w: FontWeight.w400, h: 1.5)),
                    ]),
                  ),
                  const Spacer(),
                  Row(children: [
                    for (var k = 0; k < 3; k++)
                      AnimatedContainer(duration: const Duration(milliseconds: 250), width: k == _i ? 26 : 8, height: 8, margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: k == _i ? Z.forest : Z.mint, borderRadius: BorderRadius.circular(8))),
                    const Spacer(),
                    if (_i == 2)
                      Tap(onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignIn())), child: Padding(padding: const EdgeInsets.only(right: 14), child: Text('Sign in', style: t(14, w: FontWeight.w700, c: Z.forest)))),
                    Tap(
                      onTap: _next,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 58,
                        width: _i == 2 ? 156 : 58,
                        decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(40), boxShadow: [BoxShadow(color: Z.forest.withValues(alpha: .3), blurRadius: 16, offset: const Offset(0, 6))]),
                        alignment: Alignment.center,
                        child: _i == 2 ? Text('Get started', style: t(15, w: FontWeight.w700, c: Colors.white)) : const ZIcon('arrowr', size: 22, color: Colors.white, stroke: 2.2),
                      ),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ]),
      );
}

Widget _rounded(Widget child) => ClipRRect(borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)), child: child);

Widget _chip(String a, String b, {bool dark = false}) => Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 9),
      decoration: BoxDecoration(color: dark ? Z.forest : Colors.white, borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomLeft: Radius.circular(16), bottomRight: Radius.circular(4)), boxShadow: Z.lift),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(a, style: t(15, w: FontWeight.w800, c: dark ? Colors.white : Z.ink)),
        Text(b, style: t(10.5, w: FontWeight.w600, c: dark ? Z.lime : Z.leaf)),
      ]),
    );

class _Art1 extends StatelessWidget {
  const _Art1();
  @override
  Widget build(BuildContext context) => _rounded(Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0D5318), Color(0xFF1A8A35)])),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .07)))),
          Align(alignment: const Alignment(0, 1.25), child: Container(width: 360, height: 360, decoration: BoxDecoration(shape: BoxShape.circle, color: Z.mint.withValues(alpha: .95)))),
          Align(alignment: Alignment.bottomCenter, child: FractionallySizedBox(heightFactor: .86, child: Image.asset('assets/photos/w_headphones_cut.png', fit: BoxFit.contain, alignment: Alignment.bottomCenter))),
          Align(alignment: const Alignment(-.85, -.35), child: _chip('Jambo!', 'Swahili')),
          Align(alignment: const Alignment(.88, -.05), child: _chip('Ẹ kú àárọ̀', 'Yorùbá', dark: true)),
          Align(alignment: const Alignment(-.9, .45), child: _chip('Sawubona', 'isiZulu')),
          Align(alignment: const Alignment(.85, .62), child: _chip('Sannu', 'Hausa')),
        ]),
      ));
}

class _Art2 extends StatelessWidget {
  const _Art2();
  @override
  Widget build(BuildContext context) => _rounded(Stack(fit: StackFit.expand, children: [
        Image.asset('assets/photos/tailors.jpg', fit: BoxFit.cover, alignment: const Alignment(.35, 0)),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x55000000), Color(0x00000000), Color(0x660B1930)], stops: [0, .4, 1]))),
        Align(
          alignment: const Alignment(-.82, .7),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(40), boxShadow: Z.lift),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const PicAvatar('selfie4.jpg', size: 34),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('The Lagos Girls', style: t(13, w: FontWeight.w800)), Text('sent you a 🥁 Djembe', style: t(11, c: Z.muted))]),
            ]),
          ),
        ),
        Align(
          alignment: const Alignment(.85, .25),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(color: Z.forest, borderRadius: BorderRadius.circular(30), boxShadow: Z.lift),
            child: Row(mainAxisSize: MainAxisSize.min, children: [const ZIcon('heart.f', size: 16, color: Z.lime), const SizedBox(width: 6), Text('2.4k', style: t(13.5, w: FontWeight.w800, c: Colors.white))]),
          ),
        ),
      ]));
}

class _Art3 extends StatelessWidget {
  const _Art3();
  @override
  Widget build(BuildContext context) => _rounded(Stack(fit: StackFit.expand, children: [
        Image.asset('assets/photos/w_selfie.jpg', fit: BoxFit.cover, alignment: const Alignment(.15, 0)),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x55000000), Color(0x00000000), Color(0x550B1930)], stops: [0, .4, 1]))),
        Align(
          alignment: const Alignment(.85, .72),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, boxShadow: Z.lift),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('LOS', style: t(17, w: FontWeight.w800)), Text('Lagos', style: t(10, c: Z.muted))]),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: ZIcon('flight', size: 20, color: Z.leaf)),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CPT', style: t(17, w: FontWeight.w800)), Text('Cape Town', style: t(10, c: Z.muted))]),
            ]),
          ),
        ),
        Align(
          alignment: const Alignment(-.85, .25),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
            decoration: BoxDecoration(color: Z.navy.withValues(alpha: .9), borderRadius: BorderRadius.circular(40)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const NuruFace(size: 28, glow: .6),
              const SizedBox(width: 8),
              Text('“Say Molo, they’ll smile.”', style: t(12, w: FontWeight.w600, c: Colors.white)),
            ]),
          ),
        ),
      ]));
}

// ---------------------------------------------------------------- shared auth layout

class _AuthPage extends StatelessWidget {
  final String title, sub;
  final List<Widget> children;
  final bool back;
  const _AuthPage({required this.title, required this.sub, required this.children, this.back = true});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
            Row(children: [
              if (back && Navigator.of(context).canPop()) RoundBtn('back', onTap: () => Navigator.pop(context)) else const SizedBox(height: 44),
              const Spacer(),
              Image.asset('assets/img/logo.png', width: 30),
            ]),
            const SizedBox(height: 24),
            Text(title, style: t(28, w: FontWeight.w800, c: Z.navy, ls: -.8)),
            const SizedBox(height: 8),
            Text(sub, style: t(14.5, c: Z.slate, w: FontWeight.w400, h: 1.5)),
            const SizedBox(height: 28),
            ...children,
          ]),
        ),
      );
}

Widget _or(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Row(children: [
        const Expanded(child: Divider(color: Z.border)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(text, style: t(13, c: Z.muted))),
        const Expanded(child: Divider(color: Z.border)),
      ]),
    );

Widget _socials(BuildContext context, String verb) => Column(children: [
      ZButton('$verb with Google', outline: true, lead: SvgPicture.asset('assets/brand/google.svg', width: 20), onTap: () => _social(context)),
      const SizedBox(height: 12),
      ZButton('$verb with Apple', outline: true, lead: SvgPicture.asset('assets/brand/apple.svg', width: 20), onTap: () => _social(context)),
    ]);

void _social(BuildContext context) {
  app.set(() => app.signedIn = true);
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => app.onboarded ? const ZShell() : const Questions()), (_) => false);
}

Widget _footer(BuildContext context, String q, String action, Widget page) => Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(q, style: t(14, c: Z.slate)),
        Tap(onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => page)), child: Text(action, style: t(14, w: FontWeight.w800, c: Z.forest))),
      ]),
    );

// ---------------------------------------------------------------- sign up / sign in

class SignUp extends StatefulWidget {
  const SignUp({super.key});
  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  String _email = '', _pass = '';
  bool get _ok => _email.contains('@') && _pass.length >= 8;
  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Your Africa starts here',
        sub: 'Create your account. It takes less than a minute.',
        back: false,
        children: [
          ZField('Email', 'you@email.com', icon: 'mail', type: TextInputType.emailAddress, onChanged: (v) => setState(() => _email = v.trim())),
          const SizedBox(height: 16),
          ZField('Password', 'At least 8 characters', icon: 'lock', secret: true, onChanged: (v) => setState(() => _pass = v)),
          const SizedBox(height: 10),
          Row(children: [
            for (var k = 0; k < 4; k++) Expanded(child: Container(height: 4, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: k < (_pass.length / 3).clamp(0, 4) ? Z.leaf : Z.border, borderRadius: BorderRadius.circular(4)))),
          ]),
          const SizedBox(height: 22),
          ZButton('Create account', onTap: () {
            if (_ok) app.set(() => app.email = _email);
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Verify(next: 'questions')));
          }),
          _or('or sign up with'),
          _socials(context, 'Continue'),
          const SizedBox(height: 16),
          Text('By continuing you agree to our Terms and Privacy Policy.', textAlign: TextAlign.center, style: t(12, c: Z.muted)),
          _footer(context, 'Already have an account? ', 'Sign in', const SignIn()),
        ],
      );
}

class SignIn extends StatelessWidget {
  const SignIn({super.key});
  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Welcome back 👋',
        sub: 'Your streak missed you. Sign in to pick up where you left off.',
        back: false,
        children: [
          const ZField('Email', 'you@email.com', icon: 'mail', type: TextInputType.emailAddress),
          const SizedBox(height: 16),
          const ZField('Password', 'Your password', icon: 'lock', secret: true),
          Align(
            alignment: Alignment.centerRight,
            child: Tap(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Forgot())), child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Forgot password?', style: t(13.5, w: FontWeight.w700, c: Z.forest)))),
          ),
          const SizedBox(height: 6),
          ZButton('Sign in', onTap: () {
            app.set(() => app.signedIn = true);
            Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => app.onboarded ? const ZShell() : const Questions()), (_) => false);
          }),
          _or('or sign in with'),
          _socials(context, 'Continue'),
          _footer(context, 'New to Zualingo? ', 'Create account', const SignUp()),
        ],
      );
}

// ---------------------------------------------------------------- forgot → code → reset → done

class Forgot extends StatelessWidget {
  const Forgot({super.key});
  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Forgot your password?',
        sub: 'No stress. Enter your email and we’ll send you a 6-digit code.',
        children: [
          const ZField('Email', 'you@email.com', icon: 'mail', type: TextInputType.emailAddress),
          const SizedBox(height: 24),
          ZButton('Send code', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Verify(next: 'reset')))),
        ],
      );
}

class Verify extends StatefulWidget {
  final String next; // 'questions' after sign-up, 'reset' after forgot password
  const Verify({super.key, required this.next});
  @override
  State<Verify> createState() => _VerifyState();
}

class _VerifyState extends State<Verify> {
  final _c = TextEditingController();
  final _f = FocusNode();
  int _left = 45;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) => setState(() => _left = _left > 0 ? _left - 1 : 0));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go() {
    if (widget.next == 'reset') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ResetPassword()));
    } else {
      app.set(() => app.signedIn = true);
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Questions()), (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Check your email',
        sub: 'We sent a 6-digit code to ${app.email}. It expires in 10 minutes.',
        children: [
          GestureDetector(
            onTap: () => _f.requestFocus(),
            child: Stack(children: [
              Opacity(
                opacity: 0,
                child: TextField(controller: _c, focusNode: _f, autofocus: true, keyboardType: TextInputType.number, maxLength: 6, inputFormatters: [FilteringTextInputFormatter.digitsOnly], onChanged: (v) {
                  setState(() {});
                  if (v.length == 6) _go();
                }),
              ),
              Row(children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      height: 60,
                      margin: EdgeInsets.only(right: i < 5 ? 8 : 0),
                      decoration: BoxDecoration(
                        color: i < _c.text.length ? Z.mintSoft : Colors.white,
                        borderRadius: Z.r16,
                        border: Border.all(color: i == _c.text.length ? Z.forest : (i < _c.text.length ? Z.leaf : Z.border), width: i == _c.text.length ? 2 : 1.3),
                      ),
                      alignment: Alignment.center,
                      child: Text(i < _c.text.length ? _c.text[i] : '', style: t(24, w: FontWeight.w800, c: Z.forest)),
                    ),
                  ),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Center(
            child: _left > 0
                ? Text('Resend code in 0:${_left.toString().padLeft(2, '0')}', style: t(13.5, c: Z.muted))
                : Tap(onTap: () => setState(() => _left = 45), child: Text('Resend code', style: t(13.5, w: FontWeight.w800, c: Z.forest))),
          ),
          const SizedBox(height: 26),
          ZButton('Verify', onTap: _go),
          const SizedBox(height: 14),
          Center(child: Text('Wrong email? Go back and change it.', style: t(12.5, c: Z.muted))),
        ],
      );
}

class ResetPassword extends StatelessWidget {
  const ResetPassword({super.key});
  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Set a new password',
        sub: 'Make it one you’ll remember, but nobody else would guess.',
        children: [
          const ZField('New password', 'At least 8 characters', icon: 'key', secret: true),
          const SizedBox(height: 16),
          const ZField('Confirm password', 'Type it again', icon: 'key', secret: true),
          const SizedBox(height: 24),
          ZButton('Save password', onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthDone()))),
        ],
      );
}

class AuthDone extends StatelessWidget {
  const AuthDone({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(children: [
              const Spacer(),
              Container(width: 120, height: 120, decoration: const BoxDecoration(color: Z.mintSoft, shape: BoxShape.circle), alignment: Alignment.center, child: Container(width: 76, height: 76, decoration: const BoxDecoration(color: Z.forest, shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('check', size: 38, color: Colors.white, stroke: 3))),
              const SizedBox(height: 26),
              Text('You’re all set', style: t(28, w: FontWeight.w800, c: Z.navy)),
              const SizedBox(height: 8),
              Text('Your password has been changed. Sign in and keep the streak alive.', textAlign: TextAlign.center, style: t(14.5, c: Z.slate, h: 1.5)),
              const Spacer(),
              ZButton('Back to sign in', onTap: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SignIn()), (_) => false)),
            ]),
          ),
        ),
      );
}
