import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'v4/art.dart';
import 'v4/auth.dart';
import 'v4/bills.dart';
import 'v4/explore.dart';
import 'v4/lessons.dart';
import 'v4/extras.dart';
import 'v4/questions.dart';
import 'v4/shell.dart';
import 'v4/social.dart';
import 'v4/state.dart';
import 'v4/tokens.dart';

/// Zualingo, UI build: mock data on the device only; no backend is called.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: Colors.transparent));
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await app.load();
  runApp(const ZuaLingo());
}

/// Everything in the app is drawn at 70% of its design size (the whole UI is 30% smaller).
const kScale = .7;

class Shrink extends StatelessWidget {
  final Widget child;
  const Shrink({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size / kScale;
    return MediaQuery(
      data: mq.copyWith(
        size: size,
        padding: mq.padding / kScale,
        viewPadding: mq.viewPadding / kScale,
        viewInsets: mq.viewInsets / kScale,
        devicePixelRatio: mq.devicePixelRatio * kScale,
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: Transform.scale(scale: kScale, alignment: Alignment.topLeft, child: SizedBox.fromSize(size: size, child: child)),
        ),
      ),
    );
  }
}

class ZuaLingo extends StatelessWidget {
  const ZuaLingo({super.key});
  @override
  Widget build(BuildContext context) {
    // ?screen=… opens a screen directly (design review on web).
    final q = Uri.base.queryParameters;
    final tab = int.tryParse(q['tab'] ?? '');
    final Widget home = switch (q['screen']) {
      'onboarding' => const Onboarding(),
      'signup' => const SignUp(),
      'signin' => const SignIn(),
      'forgot' => const Forgot(),
      'verify' => const Verify(next: 'reset'),
      'reset' => const ResetPassword(),
      'done' => const AuthDone(),
      'questions' => const Questions(),
      'bills' => const BillsScreen(),
      'post' => const CreatePost(),
      'person' => const PersonScreen('kofi.walks'),
      'cook' => ClassScreen(cookClasses.first),
      'flights' => const FlightsScreen(),
      'movies' => const MoviesScreen(),
      'place' => const PlaceScreen(img: 'stonetown.jpg', name: 'Stone Town', country: 'Zanzibar, Tanzania', lang: 'Swahili'),
      'lesson' => LessonScreen(0, app.course!.lessons.first),
      'gift' => const GiftDemo(),
      'moment' => Scaffold(backgroundColor: Z.bg, body: SafeArea(child: ListView(children: [const SizedBox(height: 10), PostCard(posts.firstWhere((p) => p.user == 'amina.k'))]))),
      _ => tab != null ? ZShell(start: tab) : const Splash(),
    };
    return MaterialApp(
      title: 'ZuaLingo',
      debugShowCheckedModeBanner: false,
      theme: zTheme(),
      builder: (context, child) => Shrink(child: child!),
      home: home,
    );
  }
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      final Widget next = !app.signedIn ? const Onboarding() : (app.onboarded ? const ZShell() : const Questions());
      Navigator.of(context).pushReplacement(PageRouteBuilder(transitionDuration: const Duration(milliseconds: 500), pageBuilder: (_, __, ___) => next, transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c)));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.2), radius: 1.0, colors: [Color(0xFF14403A), Color(0xFF0B1930)])),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const NuruFace(size: 150),
              const SizedBox(height: 28),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Image.asset('assets/img/logo.png', width: 34),
                const SizedBox(width: 10),
                Text('ZuaLingo', style: t(34, w: FontWeight.w800, c: Colors.white, ls: -1)),
              ]),
              const SizedBox(height: 8),
              Text('Learn. Connect. Explore.', style: t(13, c: Colors.white60, ls: 1.5)),
            ]),
          ),
        ),
      );
}

/// Opens a giftable post with the gift panel up (design review / video capture).
class GiftDemo extends StatefulWidget {
  const GiftDemo({super.key});
  @override
  State<GiftDemo> createState() => _GiftDemoState();
}

class _GiftDemoState extends State<GiftDemo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => openGifts(context, posts.firstWhere((p) => p.user == 'amina.k')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: Z.bg, body: SafeArea(child: ListView(children: [const SizedBox(height: 10), PostCard(posts.firstWhere((p) => p.user == 'amina.k'))])));
}
