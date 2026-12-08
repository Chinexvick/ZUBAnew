import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/places.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'screens/auth.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'ui/kit.dart';
import 'ui/nuru_bot.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent));
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ZuaLingo());
}

class ZuaLingo extends StatelessWidget {
  const ZuaLingo({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'ZuaLingo',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(false),
        darkTheme: buildTheme(true),
        themeMode: store.dark ? ThemeMode.dark : ThemeMode.light,
        themeAnimationDuration: const Duration(milliseconds: 450),
        home: const Splash(),
      ),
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
    _start();
  }

  Future<void> _start() async {
    final t = Future.delayed(const Duration(milliseconds: 1400));
    await Future.wait([store.load(), Places.load()]);
    await t;
    if (!mounted) return;
    final Widget next = store.user != null ? const Shell() : (store.prefs['onboarded'] == true ? const AuthScreen(login: true) : const Onboarding());
    Navigator.of(context).pushReplacement(fade(next));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const NuruBot(size: 260, emotion: 'happy', dark: true),
          const SizedBox(height: 18),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/img/logo.png', width: 34),
            const SizedBox(width: 10),
            Text('ZuaLingo', style: display(40, color: Colors.white)),
          ]),
          const SizedBox(height: 6),
          const Text('Experience Africa', style: TextStyle(color: Colors.white54, letterSpacing: 2, fontSize: 12)),
        ]),
      ),
    );
  }
}
