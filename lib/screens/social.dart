import 'dart:async';
import 'package:flutter/material.dart';
import '../ui/zi.dart';
import '../core/api.dart';
import '../core/places.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import 'trips.dart';

/// Generic "load this endpoint" page with pull-to-refresh.
class _Loader extends StatefulWidget {
  final String path;
  final String title;
  final Widget Function(BuildContext, Map, Future<void> Function()) builder;
  final List<Widget> actions;
  final Duration? poll;
  const _Loader({required this.path, required this.title, required this.builder, this.actions = const [], this.poll});
  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  Map? _r;
  Object? _err;
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _load();
    if (widget.poll != null) _t = Timer.periodic(widget.poll!, (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.get(widget.path);
      if (mounted) {
        setState(() {
          _r = r;
          _err = null;
        });
      }
    } catch (e) {
      if (mounted && _r == null) setState(() => _err = e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title, style: display(26, color: context.p.text)), actions: widget.actions),
        body: _err != null
            ? ErrorView(_err!, _load)
            : _r == null
                ? const Loading()
                : RefreshIndicator(onRefresh: _load, child: widget.builder(context, _r!, _load)),
      );
}

Widget _empty(BuildContext c, IconData icon, String text) => ListView(children: [
      const SizedBox(height: 120),
      Center(child: Container(width: 76, height: 76, decoration: BoxDecoration(color: c.p.card2, shape: BoxShape.circle), child: Icon(icon, size: 34, color: c.p.sub))),
      const SizedBox(height: 10),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 40), child: Text(text, textAlign: TextAlign.center, style: TextStyle(color: c.p.sub, height: 1.4))),
    ]);

// ------------------------------------------------------------------ messages
class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Loader(
        path: '/chats',
        title: 'Messages',
        actions: [IconButton(icon: const Icon(ZI.edit), onPressed: () => Navigator.of(context).push(fade(const FriendsScreen(pickToChat: true))))],
        poll: const Duration(seconds: 8),
        builder: (c, r, _) {
          final chats = r['chats'] as List;
          final who = r['who'] as Map;
          if (chats.isEmpty) return _empty(c, ZI.comment, 'No messages yet. Say hello to a friend or a traveller you met.');
          return ListView(children: [
            for (final ch in chats)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                leading: Avatar(who[ch['u']]?['ph'], who[ch['u']]?['n'] ?? ch['u'], size: 50),
                title: Text(who[ch['u']]?['n'] ?? ch['u'], style: TextStyle(fontWeight: FontWeight.w700, color: c.p.text)),
                subtitle: Text(ch['last']['t'] ?? (ch['last']['g'] != null ? 'GIF' : ''), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.p.sub)),
                trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(ago(ch['last']['at']), style: TextStyle(color: c.p.sub, fontSize: 12)),
                  if ((ch['unread'] ?? 0) > 0) Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2), decoration: BoxDecoration(color: Zc.leaf, borderRadius: BorderRadius.circular(10)), child: Text('${ch['unread']}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
                ]),
                onTap: () => Navigator.of(c).push(fade(ChatThread(user: ch['u'], who: who[ch['u']] ?? {}))),
              ),
          ]);
        },
      );
}

class ChatThread extends StatefulWidget {
  final String user;
  final Map who;
  const ChatThread({super.key, required this.user, required this.who});
  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  List _m = [];
  bool _can = true;
  final _t = TextEditingController();
  final _sc = ScrollController();
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/chat?u=${Uri.encodeComponent(widget.user)}');
      final grew = (r['messages'] as List).length != _m.length;
      if (mounted) {
        setState(() {
          _m = r['messages'];
          _can = r['canMessage'] != false;
        });
      }
      if (grew) Future.delayed(const Duration(milliseconds: 80), () => _sc.hasClients ? _sc.jumpTo(_sc.position.maxScrollExtent) : null);
    } catch (_) {}
  }

  Future<void> _send() async {
    final t = _t.text.trim();
    if (t.isEmpty) return;
    _t.clear();
    try {
      await api.post('/chat', {'u': widget.user, 'text': t});
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final me = store.user?['username'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [Avatar(widget.who['ph'], widget.who['n'] ?? widget.user, size: 36), const SizedBox(width: 10), Text(widget.who['n'] ?? widget.user, style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 17))]),
      ),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _sc,
            padding: const EdgeInsets.all(14),
            itemCount: _m.length,
            itemBuilder: (_, i) {
              final m = _m[i];
              final mine = m['f'] == me;
              return Align(
                alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .75),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: mine ? (p.dark ? Colors.white : Zc.green) : p.card, borderRadius: BorderRadius.circular(18), border: mine ? null : Border.all(color: p.line)),
                  child: m['g'] != null ? ClipRRect(borderRadius: BorderRadius.circular(12), child: NetImg(m['g'], width: 200, height: 150)) : Text(m['t'] ?? '', style: TextStyle(color: mine ? (p.dark ? Colors.black : Colors.white) : p.text, height: 1.35)),
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: _can
                ? Row(children: [
                    Expanded(child: TextField(controller: _t, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Message…'))),
                    IconButton(onPressed: _send, icon: Icon(ZI.arrow_up, color: p.dark ? Colors.white : Zc.green)),
                  ])
                : Padding(padding: const EdgeInsets.all(12), child: Text("You can't message this person right now.", style: TextStyle(color: p.sub))),
          ),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ friends
class FriendsScreen extends StatefulWidget {
  final bool pickToChat;
  const FriendsScreen({super.key, this.pickToChat = false});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  Map? _r;
  List _found = [];
  String _q = '';
  Timer? _deb;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/friends');
      if (mounted) setState(() => _r = r);
    } catch (_) {}
  }

  void _search(String q) {
    _q = q.trim();
    _deb?.cancel();
    _deb = Timer(const Duration(milliseconds: 350), () async {
      if (_q.length < 2) return setState(() => _found = []);
      try {
        final r = await api.get('/users?q=${Uri.encodeComponent(_q)}');
        if (mounted) setState(() => _found = r['people'] ?? []);
      } catch (_) {}
    });
  }

  Future<void> _act(String path, String u, String ok) async {
    try {
      await api.post(path, {'u': u});
      if (mounted) toast(context, ok);
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Widget _person(Map w, {Widget? trailing}) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading: Avatar(w['ph'], w['n'] ?? w['u'], size: 46),
        title: Text(w['n'] ?? w['u'], style: TextStyle(fontWeight: FontWeight.w700, color: context.p.text)),
        subtitle: Text('@${w['u']}${(w['hc'] ?? '') != '' ? ' · ${w['hc']}' : ''}', style: TextStyle(color: context.p.sub)),
        trailing: trailing,
        onTap: () => Navigator.of(context).push(fade(ChatThread(user: w['u'], who: w))),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final r = _r;
    return Scaffold(
      appBar: AppBar(title: Text(widget.pickToChat ? 'New message' : 'Friends', style: display(26, color: p.text))),
      body: r == null
          ? const Loading()
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(children: [
                Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 10), child: TextField(onChanged: _search, decoration: const InputDecoration(hintText: 'Find people by name or @username', prefixIcon: Icon(ZI.search)))),
                for (final w in _found) _person(w, trailing: IconButton(icon: const Icon(ZI.user_plus), onPressed: () => _act('/friends/request', w['u'], 'Friend request sent'))),
                if ((r['incoming'] as List).isNotEmpty) ...[
                  Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 6), child: Text('Requests', style: display(20, color: p.text))),
                  for (final w in r['incoming'])
                    _person(w, trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(ZI.check_circle, color: Zc.leaf), onPressed: () => _act('/friends/accept', w['u'], 'You are now friends 🎉')),
                      IconButton(icon: const Icon(ZI.cancel), onPressed: () => _act('/friends/decline', w['u'], 'Request declined')),
                    ])),
                ],
                Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 6), child: Text('Friends', style: display(20, color: p.text))),
                if ((r['friends'] as List).isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('Search above to find friends and travellers.', style: TextStyle(color: p.sub))),
                for (final w in r['friends']) _person(w, trailing: const Icon(ZI.comment)),
              ]),
            ),
    );
  }
}

// ------------------------------------------------------------------ groups
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});
  @override
  Widget build(BuildContext context) => _Loader(
        path: '/groups',
        title: 'Groups',
        builder: (c, r, reload) {
          final gs = r['groups'] as List;
          if (gs.isEmpty) return _empty(c, ZI.users, 'No groups yet. Communities for every language and city are coming.');
          return ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
            for (final g in gs)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                leading: CircleAvatar(radius: 24, backgroundColor: Zc.mint, child: Text((g['n'] as String).isNotEmpty ? (g['n'] as String)[0].toUpperCase() : '#', style: const TextStyle(color: Zc.green, fontWeight: FontWeight.w800))),
                title: Text(g['n'], style: TextStyle(fontWeight: FontWeight.w700, color: c.p.text)),
                subtitle: Text('${g['m']} members${(g['ab'] ?? '') != '' ? ' · ${g['ab']}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.p.sub)),
                trailing: g['j'] == true
                    ? const Icon(ZI.chev_right)
                    : Pill(g['pend'] == true ? 'Requested' : 'Join', expand: false, height: 36, onTap: g['pend'] == true
                        ? null
                        : () async {
                            try {
                              await api.post('/groups/join', {'id': g['id']});
                              await reload();
                            } catch (e) {
                              if (c.mounted) toast(c, e);
                            }
                          }),
                onTap: g['j'] == true ? () => Navigator.of(c).push(fade(GroupChat(id: g['id'], name: g['n']))) : null,
              ),
          ]);
        },
      );
}

class GroupChat extends StatefulWidget {
  final String id, name;
  const GroupChat({super.key, required this.id, required this.name});
  @override
  State<GroupChat> createState() => _GroupChatState();
}

class _GroupChatState extends State<GroupChat> {
  List _m = [];
  Map _who = {};
  final _t = TextEditingController();
  final _sc = ScrollController();
  Timer? _poll;
  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/groups/chat?id=${Uri.encodeComponent(widget.id)}');
      final grew = (r['messages'] as List).length != _m.length;
      if (mounted) {
        setState(() {
          _m = r['messages'];
          _who = {..._who, ...?r['who']};
        });
      }
      if (grew) Future.delayed(const Duration(milliseconds: 80), () => _sc.hasClients ? _sc.jumpTo(_sc.position.maxScrollExtent) : null);
    } catch (_) {}
  }

  Future<void> _send() async {
    final t = _t.text.trim();
    if (t.isEmpty) return;
    _t.clear();
    try {
      await api.post('/groups/chat', {'id': widget.id, 'text': t});
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final me = store.user?['username'];
    return Scaffold(
      appBar: AppBar(title: Text(widget.name, style: display(22, color: p.text))),
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _sc,
            padding: const EdgeInsets.all(14),
            itemCount: _m.length,
            itemBuilder: (_, i) {
              final m = _m[i];
              final mine = m['u'] == me;
              final w = _who[m['u']] ?? {};
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (!mine) ...[Avatar(w['ph'], w['n'] ?? m['u'] ?? '', size: 28), const SizedBox(width: 6)],
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                      decoration: BoxDecoration(color: mine ? (p.dark ? Colors.white : Zc.green) : p.card, borderRadius: BorderRadius.circular(18), border: mine ? null : Border.all(color: p.line)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Text(w['n'] ?? m['u'] ?? '', style: TextStyle(color: p.dark ? Zc.lime : Zc.greenText, fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(m['del'] == true ? 'Message deleted' : (m['t'] ?? (m['k'] == 'text' ? '' : '[${m['k']}]')), style: TextStyle(color: mine ? (p.dark ? Colors.black : Colors.white) : p.text)),
                      ]),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: _t, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Message the group…'))),
              IconButton(onPressed: _send, icon: Icon(ZI.arrow_up, color: p.dark ? Colors.white : Zc.green)),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ ask locals
class LocalsScreen extends StatefulWidget {
  const LocalsScreen({super.key});
  @override
  State<LocalsScreen> createState() => _LocalsScreenState();
}

class _LocalsScreenState extends State<LocalsScreen> {
  String _country = (store.user?['homeCountry'] as String?)?.isNotEmpty == true ? store.user!['homeCountry'] : 'Nigeria';
  Map? _r;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _r = null);
    try {
      final r = await api.get('/locals?country=${Uri.encodeComponent(_country)}');
      if (mounted) setState(() => _r = r);
    } catch (e) {
      if (mounted) setState(() => _r = {'questions': [], 'helpers': [], 'who': {}});
    }
  }

  Future<void> _ask() async {
    final c = TextEditingController();
    final q = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Ask locals in $_country', style: display(24, color: ctx.p.text)),
          const SizedBox(height: 12),
          TextField(controller: c, autofocus: true, maxLines: 4, maxLength: 600, decoration: const InputDecoration(hintText: 'Where can I eat the best suya in Abuja?')),
          const SizedBox(height: 10),
          Pill('Ask', onTap: () => Navigator.pop(ctx, c.text.trim())),
        ]),
      ),
    );
    if (q == null || q.isEmpty) return;
    try {
      await api.post('/locals/questions', {'country': _country, 'text': q});
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _answer(String id) async {
    final c = TextEditingController();
    final a = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your answer'),
        content: TextField(controller: c, maxLines: 4, autofocus: true),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Post'))],
      ),
    );
    if (a == null || a.isEmpty) return;
    try {
      await api.post('/locals/answers', {'id': id, 'text': a});
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final qs = (_r?['questions'] as List?) ?? [];
    return Scaffold(
      appBar: AppBar(title: Text('Ask locals', style: display(26, color: p.text))),
      floatingActionButton: FloatingActionButton.extended(onPressed: _ask, backgroundColor: p.pill, foregroundColor: p.onPill, icon: const Icon(ZI.help), label: const Text('Ask')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: DropdownButtonFormField<String>(
            value: Places.countries.contains(_country) ? _country : null,
            decoration: const InputDecoration(hintText: 'Country'),
            items: [for (final c in Places.countries) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) {
              if (v == null) return;
              _country = v;
              _load();
            },
          ),
        ),
        Expanded(
          child: _r == null
              ? const Loading()
              : qs.isEmpty
                  ? _empty(context, ZI.help, 'No questions about $_country yet. Ask locals anything: food, safety, prices, where to go.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: [
                      for (final q in qs)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.line)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('@${q['by']} · ${ago(q['at'])}', style: TextStyle(color: p.sub, fontSize: 12.5)),
                            const SizedBox(height: 4),
                            Text(q['q'], style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 16)),
                            for (final a in q['a']) Padding(padding: const EdgeInsets.only(top: 10), child: Text('@${a['by']}: ${a['x']}', style: TextStyle(color: p.text, height: 1.4))),
                            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _answer(q['id']), child: const Text('Answer'))),
                          ]),
                        ),
                    ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ notifications
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () => api.post('/notifications/read', {}).catchError((_) => null));
  }

  @override
  Widget build(BuildContext context) => _Loader(
        path: '/notifications',
        title: 'Notifications',
        builder: (c, r, _) {
          final ns = r['notifications'] as List;
          if (ns.isEmpty) return _empty(c, ZI.bell, "You're all caught up.");
          return ListView(children: [
            for (final n in ns)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: n['read'] == true ? c.p.card2 : Zc.mint,
                  child: Icon(const {'gift': ZI.gift, 'trip': ZI.flight, 'payment': ZI.card, 'social': ZI.heart, 'security': ZI.lock, 'welcome': ZI.spark, 'group': ZI.users, 'bill': ZI.bill, 'local': ZI.users}[n['kind']] ?? ZI.bell, size: 20, color: c.p.dark ? Zc.lime : Zc.green),
                ),
                title: Text(n['text'], style: TextStyle(color: c.p.text, fontWeight: n['read'] == true ? FontWeight.w400 : FontWeight.w700, height: 1.35)),
                subtitle: Text(ago(DateTime.parse(n['created_at']).millisecondsSinceEpoch), style: TextStyle(color: c.p.sub, fontSize: 12)),
                onTap: n['data']?['trip'] != null ? () => Navigator.of(c).push(fade(TripScreen(ref: n['data']['trip']))) : null,
              ),
          ]);
        },
      );
}
