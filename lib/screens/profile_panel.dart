import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'kyc.dart';
import 'onboarding.dart';
import 'premium.dart';
import 'settings.dart';
import 'social.dart';
import 'trips.dart';

/// The profile & settings panel. It grows out of the profile picture in the top-right corner.
Future<void> showProfilePanel(BuildContext context) {
  store.tap();
  return showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, __, ___) => const _Panel(),
    transitionBuilder: (ctx, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
      return Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14 * a.value, sigmaY: 14 * a.value),
              child: Container(color: Colors.black.withValues(alpha: .35 * a.value)),
            ),
          ),
        ),
        ScaleTransition(
          scale: Tween(begin: .2, end: 1.0).animate(c),
          alignment: const Alignment(.92, -.92),
          child: FadeTransition(opacity: CurvedAnimation(parent: a, curve: const Interval(0, .6)), child: child),
        ),
      ]);
    },
  );
}

class _Panel extends StatelessWidget {
  const _Panel();
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 12, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 400, maxHeight: MediaQuery.sizeOf(context).height * .9),
            child: Material(
              color: Colors.transparent,
              child: ListenableBuilder(listenable: store, builder: (context, _) => _content(context)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final p = context.p;
    final u = store.user ?? {};
    final name = (u['name'] as String?)?.isNotEmpty == true ? u['name'] : (u['username'] ?? 'You');
    void open(Widget page) {
      Navigator.pop(context);
      Navigator.of(context).push(fade(page));
    }

    return Container(
      decoration: BoxDecoration(
        color: p.bg2,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 40, offset: const Offset(0, 20))],
        border: Border.all(color: p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
        // header: picture, name, username
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 14, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.dark ? [Zc.surface2, Zc.night2] : [Zc.green, const Color(0xFF167A27)],
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Hero(tag: 'me-avatar', child: Avatar(u['photo'], name, size: 72, ring: true)),
              const Spacer(),
              RoundBtn(Icons.close_rounded, onImage: true, size: 38, onTap: () => Navigator.pop(context)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Flexible(child: Text(name, style: display(28, color: Colors.white), overflow: TextOverflow.ellipsis)),
              if (store.prefs['kyc'] == 'successful') const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.verified_rounded, color: Zc.lime, size: 20)),
            ]),
            Text('@${u['username'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 14),
            Row(children: [
              _badge(store.premium ? '👑 Premium' : 'Free plan'),
              const SizedBox(width: 8),
              _badge('🗣️ ${store.language}'),
            ]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Row(children: [
            Expanded(child: _quick(context, Icons.edit_rounded, 'Edit profile', () => open(const EditProfile()))),
            const SizedBox(width: 8),
            Expanded(child: _quick(context, Icons.flight_takeoff_rounded, 'My trips', () => open(const TripsScreen()))),
            const SizedBox(width: 8),
            Expanded(child: _quick(context, Icons.forum_rounded, 'Messages', () => open(const ChatsScreen()))),
          ]),
        ),
        _group(context, 'Appearance', [
          _row(context, p.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, 'Dark mode', trailing: Switch(value: store.dark, activeTrackColor: Zc.leaf, onChanged: (v) => store.set('dark', v))),
        ]),
        _group(context, 'Account', [
          _row(context, Icons.workspace_premium_rounded, store.premium ? 'Premium (active)' : 'Get Premium', onTap: () => open(const PremiumScreen())),
          _row(context, Icons.verified_user_outlined, store.prefs['kyc'] == 'successful' ? 'Identity verified' : 'Verify identity', onTap: () => open(const KycIntro())),
          _row(context, Icons.translate_rounded, 'Language & level', onTap: () => open(const LanguageSettings())),
          _row(context, Icons.graphic_eq_rounded, "Nuru's voice", onTap: () => open(const VoiceSettings())),
          _row(context, Icons.stars_rounded, 'Points & gifts', onTap: () => open(const PointsScreen())),
        ]),
        _group(context, 'Social', [
          _row(context, Icons.notifications_none_rounded, 'Notifications', onTap: () => open(const InboxScreen())),
          _row(context, Icons.people_alt_outlined, 'Friends', onTap: () => open(const FriendsScreen())),
          _row(context, Icons.groups_2_outlined, 'Groups', onTap: () => open(const GroupsScreen())),
          _row(context, Icons.travel_explore_rounded, 'Ask locals', onTap: () => open(const LocalsScreen())),
        ]),
        _group(context, 'Settings', [
          _row(context, Icons.tune_rounded, 'Notification settings', onTap: () => open(const NotifySettings())),
          _row(context, Icons.shield_outlined, 'Privacy & security', onTap: () => open(const PrivacySettings())),
          _row(context, Icons.help_outline_rounded, 'Help & about', onTap: () => open(const AboutScreen())),
          _row(context, Icons.logout_rounded, 'Sign out', danger: true, onTap: () async {
            final nav = Navigator.of(context);
            await store.signOut();
            nav.pushAndRemoveUntil(fade(const Onboarding()), (_) => false);
          }),
        ]),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Image.asset('assets/img/zuba.png', width: 14),
          const SizedBox(width: 6),
          Text('ZuaLingo 1.0 · Powered by ZUBA', style: TextStyle(color: p.sub, fontSize: 12)),
        ]),
        const SizedBox(height: 18),
      ]),
    );
  }

  Widget _badge(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
      );

  Widget _quick(BuildContext context, IconData i, String t, VoidCallback onTap) => Press(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: context.p.card2, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Icon(i, color: context.p.dark ? Colors.white : Zc.green),
            const SizedBox(height: 6),
            Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.p.text)),
          ]),
        ),
      );

  Widget _group(BuildContext context, String title, List<Widget> rows) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(8, 0, 0, 6), child: Text(title.toUpperCase(), style: TextStyle(color: context.p.sub, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1))),
          Container(decoration: BoxDecoration(color: context.p.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: context.p.line)), child: Column(children: rows)),
        ]),
      );

  Widget _row(BuildContext context, IconData icon, String t, {VoidCallback? onTap, Widget? trailing, bool danger = false}) {
    final p = context.p;
    return Press(
      scale: .985,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: trailing != null ? 4 : 13),
        child: Row(children: [
          Icon(icon, size: 21, color: danger ? Zc.danger : p.text),
          const SizedBox(width: 12),
          Expanded(child: Text(t, style: TextStyle(color: danger ? Zc.danger : p.text, fontWeight: FontWeight.w500, fontSize: 15))),
          trailing ?? Icon(Icons.chevron_right_rounded, color: p.sub),
        ]),
      ),
    );
  }
}
