import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'art.dart';
import 'auth.dart';
import 'bills.dart';
import 'extras.dart';
import 'icons.dart';
import 'lessons.dart';
import 'shell.dart';
import 'social.dart';
import 'state.dart';
import 'tokens.dart';
import 'widgets.dart';
import 'zuba.dart';

Future<void> changePhoto(BuildContext context) async {
  if (kIsWeb) return toast(context, 'Photo picker works in the phone app');
  try {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1200);
    if (f != null) app.set(() => app.avatarPath = f.path);
  } catch (_) {}
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final top = MediaQuery.of(context).padding.top;
          final grid = [...app.myPosts.map((p) => p['photo'] as String), 'w_selfie.jpg', 'zanzi_sunset.jpg', 'zanzibar.jpg', 'fruits.jpg', 'citadel.jpg', 'amboseli.jpg'];
          return ListView(padding: EdgeInsets.only(bottom: navRoom + MediaQuery.of(context).padding.bottom), children: [
            // header
            SizedBox(
              height: 190 + top,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  bottom: 56,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                    child: Container(
                      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D5318), Color(0xFF1A8A35)])),
                      child: CustomPaint(painter: ArcPattern(Colors.white.withValues(alpha: .08))),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  top: top + 10,
                  child: Row(children: [
                    Text('Profile', style: t(20, w: FontWeight.w800, c: Colors.white)),
                    const Spacer(),
                    _glass('share', () => toast(context, 'Profile link copied')),
                    const SizedBox(width: 8),
                    _glass('chat', () => go(context, const MessagesScreen())),
                  ]),
                ),
                Positioned(
                  left: 20,
                  bottom: 0,
                  child: Tap(
                    onTap: () => changePhoto(context),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const MeAvatar(size: 100)),
                      Positioned(right: 2, bottom: 6, child: Container(width: 32, height: 32, decoration: BoxDecoration(color: Z.forest, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)), alignment: Alignment.center, child: const ZIcon('camera', size: 15, color: Colors.white, stroke: 2))),
                    ]),
                  ),
                ),
                Positioned(
                  right: 20,
                  bottom: 8,
                  child: Tap(
                    onTap: () => go(context, const EditProfileScreen()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: Z.border, width: 1.3)),
                      child: Row(children: [const ZIcon('edit', size: 16), const SizedBox(width: 6), Text('Edit profile', style: t(13.5, w: FontWeight.w700))]),
                    ),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Text(app.name, style: t(22, w: FontWeight.w800)), const SizedBox(width: 6), const ZIcon('verified', size: 19, color: Z.leaf)]),
                Text('@${app.username} · ${app.country}', style: t(13, c: Z.muted)),
                const SizedBox(height: 8),
                Text(app.bio, style: t(14, w: FontWeight.w400, h: 1.45)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Tag('Learning ${app.language.name} ${app.language.flag}', bg: Z.mintSoft, fg: Z.forest),
                  Tag('${app.streak}-day streak', icon: 'flame', bg: const Color(0xFFFFF4E0), fg: const Color(0xFFB45A06)),
                ]),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
                  child: Row(children: [
                    _stat('${grid.length}', 'Moments'),
                    _stat('2,184', 'Followers'),
                    _stat('${app.following.length + 312}', 'Following'),
                    _stat(compact(app.zuba), 'ZUBA'),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [Z.navy, Color(0xFF123A35)]), borderRadius: Z.r20),
                child: Row(children: [
                  const ZIcon('crown', size: 26, color: Z.sun, stroke: 2),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Zualingo Premium', style: t(15, w: FontWeight.w800, c: Colors.white)), Text('Every lesson, offline audio, no ads', style: t(12, c: Colors.white70))])),
                  Tap(onTap: () => go(context, const PremiumScreen()), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: Z.sun, borderRadius: BorderRadius.circular(30)), child: Text('Upgrade', style: t(12.5, w: FontWeight.w800, c: Z.navy)))),
                ]),
              ),
            ),
            SectionHead('My moments', action: 'New', onAction: () => go(context, const CreatePost())),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: .82,
              children: [for (final g in grid.take(6)) ClipRRect(borderRadius: Z.r12, child: Image.asset('assets/photos/${g.startsWith('/') ? 'zanzibar.jpg' : g}', fit: BoxFit.cover))],
            ),
            const SizedBox(height: 24),
            ...settingsGroups(context),
          ]);
        },
      );

  Widget _glass(String icon, VoidCallback onTap) => Tap(
        onTap: onTap,
        child: Container(width: 40, height: 40, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), shape: BoxShape.circle, border: Border.all(color: Colors.white24)), alignment: Alignment.center, child: ZIcon(icon, size: 18, color: Colors.white)),
      );

  Widget _stat(String v, String l) => Expanded(child: Column(children: [Text(v, style: t(17, w: FontWeight.w800)), const SizedBox(height: 2), Text(l, style: t(11.5, c: Z.muted))]));
}

/// Every setting in the app, grouped.
List<Widget> settingsGroups(BuildContext context) {
  void pick(String key, String title, List<String> options) => go(context, ChoiceScreen(title, key, options));
  bool tg(String k) => app.toggles[k] ?? false;
  void set(String k, bool v) => app.set(() => app.toggles[k] = v);
  return [
    Group(title: 'Account', children: [
      SetRow('user', 'Edit profile', sub: 'Photo, name, username, bio', onTap: () => go(context, const EditProfileScreen())),
      SetRow('at', 'Username', value: '@${app.username}', onTap: () => go(context, const EditProfileScreen())),
      SetRow('mail', 'Email', value: app.email, onTap: () => go(context, const EditProfileScreen())),
      SetRow('phone', 'Phone number', value: app.phone, onTap: () => go(context, const EditProfileScreen())),
      SetRow('key', 'Change password', onTap: () => go(context, const ChangePasswordScreen())),
      SetRow('shield', 'Verify your ID', value: '2 of 3', onTap: () => go(context, const VerifyScreen())),
      SetRow('globe', 'Linked accounts', value: 'Google', onTap: () => pick('linked', 'Linked accounts', ['Google', 'Apple', 'None'])),
    ]),
    Group(title: 'Learning', children: [
      SetRow('translate', 'Language I’m learning', value: '${app.language.flag} ${app.language.name}', onTap: () => pickLanguage(context)),
      SetRow('target', 'My level', value: ['New to it', 'A few words', 'Conversational', 'Fluent'][app.level], onTap: () => go(context, ChoiceScreen('My level', 'level', const ['New to it', 'A few words', 'Conversational', 'Fluent']))),
      SetRow('clock', 'Daily goal', value: '${app.dailyMins} min', onTap: () => go(context, ChoiceScreen('Daily goal', 'daily', const ['5 min', '10 min', '15 min', '20 min', '30 min']))),
      SetRow('bell', 'Practice reminder', value: app.choices['reminder'], onTap: () => pick('reminder', 'Practice reminder', ['7:00 AM', '12:30 PM', '7:30 PM', '9:00 PM'])),
      SetRow('headset', 'Lesson voices', value: app.choices['lessonVoice'], onTap: () => pick('lessonVoice', 'Lesson voices', ['Mix all 5 voices', 'Female voices', 'Male voices'])),
      SetRow('wave', 'Playback speed', value: app.choices['speed'], onTap: () => pick('speed', 'Playback speed', ['Slow', 'Normal', 'Fast'])),
      SetRow('download', 'Download lessons for offline', on: tg('offline'), onToggle: (v) => set('offline', v)),
    ]),
    Group(title: 'Nuru, your AI', children: [
      SetRow('nuru', 'Nuru’s voice', value: app.choices['nuruVoice'], onTap: () => pick('nuruVoice', 'Nuru’s voice', ['Halima · warm', 'Daniel · calm', 'Ifeoma · upbeat', 'Sizwe · deep'])),
      SetRow('chat', 'Nuru speaks to me in', value: app.choices['nuruSpeak'], onTap: () => pick('nuruSpeak', 'Nuru speaks to me in', ['English', 'French', 'My learning language'])),
      SetRow('spark', 'Remember our chats', sub: 'Nuru keeps your goals and progress in mind', on: tg('nuruMemory'), onToggle: (v) => set('nuruMemory', v)),
      SetRow('wave', 'Natural pauses (“hmm”, “okay…”)', on: tg('nuruFillers'), onToggle: (v) => set('nuruFillers', v)),
      SetRow('trash', 'Clear Nuru history', onTap: () => toast(context, 'Nuru’s memory of past chats was cleared')),
    ]),
    Group(title: 'Privacy & social', children: [
      SetRow('lock', 'Private account', on: tg('private'), onToggle: (v) => set('private', v)),
      SetRow('pin', 'Show location on my posts', on: tg('showLocation'), onToggle: (v) => set('showLocation', v)),
      SetRow('gift', 'Who can send me gifts', value: app.choices['gifts'], onTap: () => pick('gifts', 'Who can send me gifts', ['Everyone', 'People I follow', 'No one'])),
      SetRow('comment', 'Who can comment', value: app.choices['comments'], onTap: () => pick('comments', 'Who can comment', ['Everyone', 'People I follow', 'No one'])),
      SetRow('chat', 'Who can message me', value: app.choices['messages'], onTap: () => pick('messages', 'Who can message me', ['Everyone', 'People I follow', 'No one'])),
      SetRow('eye', 'Show when I’m active', on: tg('activity'), onToggle: (v) => set('activity', v)),
      SetRow('people', 'Blocked accounts', value: '0', onTap: () {}),
    ]),
    Group(title: 'Wallet & payments', children: [
      SetRow('wallet', 'Wallet & ZUBA points', value: '${app.zuba} ZUBA', onTap: () => go(context, const BillsScreen())),
      SetRow('receipt', 'Pay bills', onTap: () => go(context, const BillsScreen())),
      SetRow('spark', 'Buy ZUBA for gifts', onTap: () => openBuyZuba(context)),
      SetRow('send', 'Withdraw ZUBA', sub: 'To your BNB Smart Chain address', onTap: () => openWithdraw(context)),
      SetRow('gift', 'Gifts received', value: '86 gifts', onTap: () {}),
      SetRow('lock', 'Transaction PIN', onTap: () {}),
      SetRow('crown', 'Premium & subscriptions', value: 'Free plan', onTap: () => go(context, const PremiumScreen())),
    ]),
    Group(title: 'Notifications', children: [
      SetRow('bell', 'Push notifications', on: tg('push'), onToggle: (v) => set('push', v)),
      SetRow('flame', 'Streak reminders', on: tg('streak'), onToggle: (v) => set('streak', v)),
      SetRow('people', 'Follows, comments & likes', on: tg('social'), onToggle: (v) => set('social', v)),
      SetRow('gift', 'Gifts', on: tg('gifts'), onToggle: (v) => set('gifts', v)),
      SetRow('pin', 'Places & events near me', on: tg('places'), onToggle: (v) => set('places', v)),
      SetRow('mail', 'Email updates', on: tg('email'), onToggle: (v) => set('email', v)),
    ]),
    Group(title: 'App', children: [
      SetRow('moon', 'Dark mode', on: tg('dark'), onToggle: (v) => set('dark', v)),
      SetRow('globe', 'App language', value: app.choices['appLang'], onTap: () => pick('appLang', 'App language', ['English', 'Français', 'Kiswahili', 'Yorùbá', 'Hausa'])),
      SetRow('wave', 'Sounds', on: tg('sounds'), onToggle: (v) => set('sounds', v)),
      SetRow('video', 'Autoplay videos', on: tg('autoplay'), onToggle: (v) => set('autoplay', v)),
      SetRow('wifi', 'Data saver', on: tg('dataSaver'), onToggle: (v) => set('dataSaver', v)),
      SetRow('key', 'Face ID / fingerprint', on: tg('biometric'), onToggle: (v) => set('biometric', v)),
      SetRow('shield', 'Two-step verification', on: tg('twoFactor'), onToggle: (v) => set('twoFactor', v)),
      SetRow('trash', 'Clear cache', value: '84 MB', onTap: () => toast(context, 'Cache cleared')),
    ]),
    Group(title: 'Support', children: [
      SetRow('help', 'Help centre', onTap: () {}),
      SetRow('chat', 'Report a problem', onTap: () {}),
      SetRow('doc', 'Terms of service', onTap: () {}),
      SetRow('lock', 'Privacy policy', onTap: () {}),
      SetRow('spark', 'About Zualingo', value: 'v1.0 · Photos by Freepik', onTap: () {}),
    ]),
    Group(children: [
      SetRow('logout', 'Log out', danger: true, onTap: () {
        app.set(() => app.signedIn = false);
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SignIn()), (_) => false);
      }),
      SetRow('trash', 'Delete account', danger: true, onTap: () => _confirmDelete(context)),
    ]),
  ];
}

void _confirmDelete(BuildContext context) => sheet(
      context,
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 60, height: 60, decoration: const BoxDecoration(color: Color(0xFFFDECE7), shape: BoxShape.circle), alignment: Alignment.center, child: const ZIcon('trash', size: 28, color: Z.coral)),
          const SizedBox(height: 14),
          Text('Leave Zualingo?', style: t(20, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Your moments, progress and ZUBA points will be deleted after 30 days. We’d really miss you.', textAlign: TextAlign.center, style: t(14, c: Z.slate, h: 1.5)),
          const SizedBox(height: 20),
          ZButton('Keep my account', onTap: () => Navigator.pop(context)),
          const SizedBox(height: 10),
          Tap(onTap: () => Navigator.pop(context), child: Padding(padding: const EdgeInsets.all(8), child: Text('Delete anyway', style: t(14, w: FontWeight.w700, c: Z.coral)))),
        ]),
      ),
    );

// ---------------------------------------------------------------- edit profile

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    var name = app.name, user = app.username, bio = app.bio, email = app.email, phone = app.phone, country = app.country;
    return Page2(
      'Edit profile',
      bottom: ZButton('Save changes', onTap: () {
        app.set(() {
          app.name = name.trim().isEmpty ? app.name : name.trim();
          app.username = user.trim().replaceAll('@', '').replaceAll(' ', '').toLowerCase();
          app.bio = bio;
          app.email = email;
          app.phone = phone;
          app.country = country;
        });
        Navigator.pop(context);
        toast(context, 'Profile updated');
      }),
      children: [
        Center(
          child: Tap(
            onTap: () => changePhoto(context),
            child: Column(children: [
              Stack(children: [
                const MeAvatar(size: 108, ring: true),
                Positioned(right: 4, bottom: 4, child: Container(width: 34, height: 34, decoration: BoxDecoration(color: Z.forest, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)), alignment: Alignment.center, child: const ZIcon('camera', size: 16, color: Colors.white, stroke: 2))),
              ]),
              const SizedBox(height: 8),
              Text('Change photo', style: t(14, w: FontWeight.w700, c: Z.leaf)),
            ]),
          ),
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            ZField('Full name', 'Your name', icon: 'user', initial: name, onChanged: (v) => name = v),
            const SizedBox(height: 14),
            ZField('Username', 'username', icon: 'at', initial: user, onChanged: (v) => user = v),
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text('✓ Available', style: t(12, w: FontWeight.w600, c: Z.leaf)))),
            const SizedBox(height: 10),
            ZField('Bio', 'Tell people what brings you to Africa', lines: 3, initial: bio, onChanged: (v) => bio = v),
            const SizedBox(height: 14),
            ZField('Email', 'you@email.com', icon: 'mail', type: TextInputType.emailAddress, initial: email, onChanged: (v) => email = v),
            const SizedBox(height: 14),
            ZField('Phone', '+234 …', icon: 'phone', type: TextInputType.phone, initial: phone, onChanged: (v) => phone = v),
            const SizedBox(height: 14),
            ZField('Country', 'Where you live', icon: 'pin', initial: country, onChanged: (v) => country = v),
          ]),
        ),
      ],
    );
  }
}

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});
  @override
  Widget build(BuildContext context) => Page2('Change password', bottom: ZButton('Update password', onTap: () {
        Navigator.pop(context);
        toast(context, 'Password updated', icon: 'key');
      }), children: const [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            ZField('Current password', '••••••••', icon: 'lock', secret: true),
            SizedBox(height: 14),
            ZField('New password', 'At least 8 characters', icon: 'key', secret: true),
            SizedBox(height: 14),
            ZField('Confirm new password', 'Type it again', icon: 'key', secret: true),
          ]),
        ),
      ]);
}

/// Pick one option; writes to app.choices (or level / daily goal).
class ChoiceScreen extends StatelessWidget {
  final String title, keyName;
  final List<String> options;
  const ChoiceScreen(this.title, this.keyName, this.options, {super.key});
  String get _current => switch (keyName) { 'level' => options[app.level], 'daily' => '${app.dailyMins} min', _ => app.choices[keyName] ?? options.first };
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) => Page2(title, children: [
          Group(children: [
            for (final o in options)
              Tap(
                onTap: () {
                  app.set(() {
                    if (keyName == 'level') {
                      app.level = options.indexOf(o);
                    } else if (keyName == 'daily') {
                      app.dailyMins = int.parse(o.split(' ').first);
                    } else {
                      app.choices[keyName] = o;
                    }
                  });
                  Navigator.pop(context);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(children: [
                    Expanded(child: Text(o, style: t(15, w: FontWeight.w600))),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: o == _current ? Z.forest : Z.border, width: o == _current ? 6 : 1.6)),
                    ),
                  ]),
                ),
              ),
          ]),
        ]),
      );
}
