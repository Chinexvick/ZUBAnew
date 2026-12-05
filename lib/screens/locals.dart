import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/places.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../ui/kit.dart';
import '../ui/zi.dart';
import 'kyc.dart';

/// Ask a local: real people from a place, who said yes to questions and passed ID verification.
/// You can only ask people in countries you have said you want to visit.
class AskLocalsScreen extends StatefulWidget {
  const AskLocalsScreen({super.key});
  @override
  State<AskLocalsScreen> createState() => _AskLocalsScreenState();
}

class _AskLocalsScreenState extends State<AskLocalsScreen> {
  Map? _me;
  Map? _inbox;
  String? _country;
  List _people = [];
  bool _busy = true, _loadingPeople = false;
  String _tab = 'find';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await api.get('/zl/locals/me');
      final i = await api.get('/zl/locals/inbox');
      if (!mounted) return;
      setState(() {
        _me = r;
        _inbox = i;
        final w = (r['wish'] as List).cast<String>();
        _country ??= w.isNotEmpty ? w.first : null;
      });
      if (_country != null) _loadPeople();
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _loadPeople() async {
    setState(() => _loadingPeople = true);
    try {
      final r = await api.get('/zl/locals/people?country=${Uri.encodeComponent(_country!)}');
      if (mounted) setState(() => _people = r['people']);
    } catch (e) {
      if (mounted) toast(context, e);
    }
    if (mounted) setState(() => _loadingPeople = false);
  }

  Future<void> _addWish() async {
    final c = await _pickCountry(context, 'Where do you want to go?');
    if (c == null) return;
    try {
      await api.post('/zl/wish', {'country': c});
      (_me!['wish'] as List).add(c);
      setState(() => _country = c);
      _loadPeople();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _optIn() async {
    final c = await _pickCountry(context, 'Which country are you from?');
    if (c == null || !mounted) return;
    final people = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final t = TextEditingController();
        return AlertDialog(
          title: const Text('Your people'),
          content: TextField(controller: t, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Tribe or community (optional)')),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('Skip')), FilledButton(onPressed: () => Navigator.pop(ctx, t.text.trim()), child: const Text('Save'))],
        );
      },
    );
    if (people == null) return;
    try {
      await api.post('/zl/locals/opt', {'on': true, 'country': c, 'people': people});
      await store.set('askLocals', true);
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _ask(Map person) async {
    final t = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ask ${person['n'] ?? person['u']}', style: display(22, color: ctx.p.text)),
          const SizedBox(height: 6),
          Text('A real question, kindly asked. Where to stay, what to eat, what to avoid, how to greet.', style: TextStyle(color: ctx.p.sub, height: 1.4)),
          const SizedBox(height: 14),
          TextField(controller: t, autofocus: true, maxLines: 4, minLines: 3, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Your question')),
          const SizedBox(height: 14),
          Pill('Send', onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (ok != true || t.text.trim().length < 5) return;
    try {
      await api.post('/zl/locals/ask', {'to': person['u'], 'text': t.text.trim()});
      if (mounted) toast(context, 'Sent. You will be told when they answer.');
      final i = await api.get('/zl/locals/inbox');
      if (mounted) setState(() => _inbox = i);
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _answer(Map q) async {
    final t = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(q['text'], style: TextStyle(color: ctx.p.text, fontWeight: FontWeight.w600, fontSize: 16, height: 1.4)),
          const SizedBox(height: 14),
          TextField(controller: t, autofocus: true, maxLines: 5, minLines: 3, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(hintText: 'Your answer')),
          const SizedBox(height: 14),
          Pill('Answer', onTap: () => Navigator.pop(ctx, true)),
        ]),
      ),
    );
    if (ok != true || t.text.trim().isEmpty) return;
    try {
      await api.post('/zl/locals/answer', {'id': q['id'], 'text': t.text.trim()});
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final me = _me;
    final wish = ((me?['wish'] as List?) ?? []).cast<String>();
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: _busy
            ? const Loading()
            : ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), children: [
                Row(children: [RoundBtn(ZI.arrow_left, onTap: () => Navigator.pop(context)), const SizedBox(width: 14), Text('Ask a local', style: display(28, color: p.text))]),
                const SizedBox(height: 20),
                _status(context, me),
                const SizedBox(height: 22),
                Row(children: [for (final t in const [['find', 'Find locals'], ['inbox', 'My questions']]) Padding(padding: const EdgeInsets.only(right: 8), child: Chip2(t[1], on: _tab == t[0], onTap: () => setState(() => _tab = t[0])))]),
                const SizedBox(height: 18),
                if (_tab == 'find') ..._find(context, wish) else ..._mine(context),
              ]),
      ),
    );
  }

  Widget _status(BuildContext context, Map? me) {
    final p = context.p;
    final on = me?['on'] == true, verified = me?['verified'] == true;
    final String t, s;
    if (!on) {
      t = 'Be a local';
      s = 'Help people who plan to visit where you are from. You only appear after you verify your ID.';
    } else if (!verified) {
      t = 'You are almost there';
      s = 'You said yes to questions about ${me!['country']}. Verify your ID and travellers can find you.';
    } else {
      t = 'You are listed';
      s = 'Travellers who want to visit ${me!['country']} can ask you questions.';
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: p.card2, borderRadius: BorderRadius.circular(24), border: Border.all(color: p.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(verified && on ? ZI.verified : ZI.users, color: p.dark ? Zc.lime : Zc.green), const SizedBox(width: 10), Text(t, style: display(19, color: p.text))]),
        const SizedBox(height: 8),
        Text(s, style: TextStyle(color: p.sub, height: 1.4)),
        const SizedBox(height: 14),
        if (!on) Pill('Say yes', height: 48, onTap: _optIn),
        if (on && !verified) Pill('Verify my ID', height: 48, onTap: () async {
          await Navigator.of(context).push(fade(const KycIntro()));
          _load();
        }),
        if (on) TextButton(onPressed: () async { await api.post('/zl/locals/opt', {'on': false}); await store.set('askLocals', false); _load(); }, child: Text('Stop being a local', style: TextStyle(color: p.sub))),
      ]),
    );
  }

  List<Widget> _find(BuildContext context, List<String> wish) {
    final p = context.p;
    return [
      Text('Where do you want to go?', style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in wish) Chip2(c, on: _country == c, onTap: () { setState(() => _country = c); _loadPeople(); }),
        Chip2('Add a country', icon: ZI.plus, onTap: _addWish),
      ]),
      const SizedBox(height: 20),
      if (wish.isEmpty) Text('Add a country you want to visit, then you can ask the people who live there.', style: TextStyle(color: p.sub, height: 1.4)),
      if (_loadingPeople) const Padding(padding: EdgeInsets.all(30), child: Loading()),
      if (!_loadingPeople && _country != null && _people.isEmpty) Text('No verified locals in $_country yet. We will show them here as soon as they join.', style: TextStyle(color: p.sub, height: 1.4)),
      for (final x in _people)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.line)),
          child: Row(children: [
            Avatar(x['ph'], x['n'] ?? x['u'] ?? '', size: 48),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Flexible(child: Text(x['n'] ?? x['u'], overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 15.5))), const SizedBox(width: 5), Icon(ZI.verified, size: 16, color: p.dark ? Zc.lime : Zc.leaf)]),
              Text([if ((x['tribe'] ?? '').toString().isNotEmpty) x['tribe'], x['country']].join(' · '), style: TextStyle(color: p.sub, fontSize: 13)),
              if ((x['answered'] ?? 0) > 0) Text('${x['answered']} answers given', style: TextStyle(color: p.sub, fontSize: 12)),
            ])),
            Pill('Ask', expand: false, height: 40, onTap: () => _ask(x)),
          ]),
        ),
    ];
  }

  List<Widget> _mine(BuildContext context) {
    final p = context.p;
    final got = ((_inbox?['got'] as List?) ?? []).cast<Map>();
    final sent = ((_inbox?['sent'] as List?) ?? []).cast<Map>();
    Widget card(Map q, {required bool mine}) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(mine ? 'You asked ${q['n'] ?? q['u']} about ${q['country']}' : '${q['n'] ?? q['u']} asked about ${q['country']}', style: TextStyle(color: p.sub, fontSize: 12.5, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(q['text'], style: TextStyle(color: p.text, fontWeight: FontWeight.w600, height: 1.4)),
            if (q['answer'] != null) ...[const SizedBox(height: 10), Text(q['answer'], style: TextStyle(color: p.text, height: 1.45))]
            else if (!mine) ...[const SizedBox(height: 12), Pill('Answer', height: 42, expand: false, onTap: () => _answer(q))]
            else ...[const SizedBox(height: 8), Text('Waiting for an answer', style: TextStyle(color: p.sub, fontSize: 13))],
          ]),
        );
    if (got.isEmpty && sent.isEmpty) return [Text('No questions yet.', style: TextStyle(color: p.sub))];
    return [
      if (got.isNotEmpty) ...[Text('Asked of you', style: display(18, color: p.text)), const SizedBox(height: 10), for (final q in got) card(q, mine: false)],
      if (sent.isNotEmpty) ...[const SizedBox(height: 10), Text('Your questions', style: display(18, color: p.text)), const SizedBox(height: 10), for (final q in sent) card(q, mine: true)],
    ];
  }
}

Future<String?> _pickCountry(BuildContext context, String title) {
  final all = Places.countries;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      var q = '';
      return StatefulBuilder(builder: (ctx, set) {
        final list = all.where((c) => c.toLowerCase().contains(q)).toList();
        return SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .72,
          child: Column(children: [
            Text(title, style: display(21, color: ctx.p.text)),
            Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), child: TextField(onChanged: (v) => set(() => q = v.trim().toLowerCase()), decoration: const InputDecoration(hintText: 'Search countries', prefixIcon: Icon(ZI.search)))),
            Expanded(child: ListView(children: [for (final c in list) ListTile(title: Text(c), onTap: () => Navigator.pop(ctx, c))])),
          ]),
        );
      });
    },
  );
}
