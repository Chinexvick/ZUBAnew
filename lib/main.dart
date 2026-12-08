import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'v4/bills.dart';
import 'v4/shell.dart';
import 'v4/tokens.dart';

/// Zualingo app, UI build: screens use mock data only; no backend is called.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: Colors.transparent));
  runApp(const ZuaLingo());
}

class ZuaLingo extends StatelessWidget {
  const ZuaLingo({super.key});
  @override
  Widget build(BuildContext context) {
    // ?tab=0..5 or ?screen=bills open a screen directly (handy for design review on web).
    final q = Uri.base.queryParameters;
    final tab = int.tryParse(q['tab'] ?? '') ?? 0;
    return MaterialApp(
      title: 'ZuaLingo',
      debugShowCheckedModeBanner: false,
      theme: zTheme(),
      home: q['screen'] == 'bills' ? const BillsScreen() : ZShell(start: tab),
    );
  }
}
