import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'course_model.dart';
import 'data/courses.dart';

/// Everything the UI remembers on this device. No backend: saved to a small JSON file.
class AppState extends ChangeNotifier {
  String name = 'Amara Okafor';
  String username = 'amara.travels';
  String bio = 'Learning Swahili one greeting at a time. Lagos → Zanzibar ✈️';
  String email = 'amara@zualingo.app';
  String phone = '+234 803 555 4417';
  String country = 'Nigeria';
  String? avatarPath; // picked from gallery
  String lang = 'swa';
  int level = 0;
  int dailyMins = 10;
  int done = 1; // lessons completed in the current course
  int streak = 12, xp = 340, zuba = 1240;
  bool onboarded = false, signedIn = false;
  Set<String> goals = {}, topics = {};
  Set<String> following = {'kofi.walks'};
  Set<String> liked = {}, saved = {};
  final Map<String, bool> toggles = {
    'push': true, 'streak': true, 'social': true, 'gifts': true, 'places': true, 'email': false,
    'private': false, 'showLocation': true, 'activity': true,
    'sounds': true, 'autoplay': true, 'dataSaver': false, 'offline': false, 'dark': false,
    'nuruMemory': true, 'nuruFillers': true, 'twoFactor': false, 'biometric': true,
  };
  final Map<String, String> choices = {
    'gifts': 'Everyone', 'comments': 'Everyone', 'messages': 'People I follow',
    'nuruVoice': 'Halima · warm', 'nuruSpeak': 'English', 'speed': 'Normal', 'appLang': 'English', 'reminder': '7:30 PM', 'lessonVoice': 'Mix all 5 voices',
  };
  final List<Map<String, dynamic>> myPosts = [];

  Course? get course => courses[lang];
  Lang get language => langOf(lang);
  int get total => course?.lessons.length ?? 12;

  void set(void Function() f) {
    f();
    notifyListeners();
    _save();
  }

  void toggleFollow(String u) => set(() => following.contains(u) ? following.remove(u) : following.add(u));
  void toggleLike(String id) => set(() => liked.contains(id) ? liked.remove(id) : liked.add(id));
  void toggleSave(String id) => set(() => saved.contains(id) ? saved.remove(id) : saved.add(id));
  void switchLang(String code) => set(() {
        lang = code;
        done = 0;
      });

  Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/zualingo_ui.json');

  Future<void> load() async {
    if (kIsWeb) return;
    try {
      final f = await _file();
      if (!await f.exists()) return;
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      name = m['name'] ?? name;
      username = m['username'] ?? username;
      bio = m['bio'] ?? bio;
      email = m['email'] ?? email;
      phone = m['phone'] ?? phone;
      country = m['country'] ?? country;
      avatarPath = m['avatar'];
      lang = m['lang'] ?? lang;
      level = m['level'] ?? 0;
      dailyMins = m['daily'] ?? 10;
      done = m['done'] ?? done;
      onboarded = m['onboarded'] ?? false;
      signedIn = m['signedIn'] ?? false;
      goals = {...(m['goals'] as List? ?? []).cast<String>()};
      topics = {...(m['topics'] as List? ?? []).cast<String>()};
      following = {...(m['following'] as List? ?? following.toList()).cast<String>()};
      (m['toggles'] as Map? ?? {}).forEach((k, v) => toggles[k] = v == true);
      (m['choices'] as Map? ?? {}).forEach((k, v) => choices[k] = '$v');
      myPosts.addAll(((m['posts'] as List?) ?? []).cast<Map<String, dynamic>>());
    } catch (_) {}
  }

  Future<void> _save() async {
    if (kIsWeb) return;
    try {
      await (await _file()).writeAsString(jsonEncode({
        'name': name, 'username': username, 'bio': bio, 'email': email, 'phone': phone, 'country': country, 'avatar': avatarPath,
        'lang': lang, 'level': level, 'daily': dailyMins, 'done': done, 'onboarded': onboarded, 'signedIn': signedIn,
        'goals': goals.toList(), 'topics': topics.toList(), 'following': following.toList(), 'toggles': toggles, 'choices': choices, 'posts': myPosts,
      }));
    } catch (_) {}
  }
}

final app = AppState();
