import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/word_service.dart';
import '../widgets/common.dart';

/// কুরআনের অনুবাদ শিখি — সবচেয়ে বেশি আসা ৩০০ শব্দ: শিখুন, অনুশীলন, তালিকা।
class WordsScreen extends StatefulWidget {
  const WordsScreen({super.key});
  @override
  State<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends State<WordsScreen> {
  WordData? data;
  SharedPreferences? p;
  Set<int> learned = {};
  int tab = 0, set = 0, idx = 0, best = 0;
  bool reveal = false, hideLearned = false;
  String? error;
  int progress = 0;
  bool building = false;
  String q = '', filter = 'সব';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    p = await SharedPreferences.getInstance();
    learned = (p!.getStringList('wl') ?? []).map(int.parse).toSet();
    best = p!.getInt('wbest') ?? 0;
    data = await WordService.cached();
    if (mounted) setState(() {});
  }

  Future<void> _build() async {
    setState(() {
      building = true;
      error = null;
      progress = 0;
    });
    try {
      final d = await WordService.build((n) {
        if (mounted) setState(() => progress = n);
      });
      data = d;
    } catch (e) {
      error = 'ডেটা আনা যায়নি। ইন্টারনেট চালু করে আবার চেষ্টা করুন।';
    }
    if (mounted) setState(() => building = false);
  }

  void _save() => p!.setStringList('wl', learned.map((e) => '$e').toList());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('কুরআনের অনুবাদ শিখি')),
      body: p == null ? const Center(child: CircularProgressIndicator()) : data == null ? _setup(context) : _main(context),
    );
  }

  Widget _setup(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.translate_rounded, size: 64, color: Brand.gold),
            const SizedBox(height: 14),
            const Text('সবচেয়ে বেশি আসা ৩০০ শব্দ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
            const SizedBox(height: 8),
            Text('প্রথমবার ইন্টারনেট থেকে শব্দের ডেটা এনে গণনা করা হবে (১১৪টি সূরা)। এরপর ফোনে জমা থাকবে, অফলাইনেও চলবে।', textAlign: TextAlign.center, style: TextStyle(color: context.softText, height: 1.6)),
            const SizedBox(height: 20),
            if (building) ...[
              LinearProgressIndicator(value: progress / 114),
              const SizedBox(height: 8),
              Text('${bn(progress)} / ১১৪ সূরা'),
            ] else
              FilledButton(onPressed: _build, child: const Text('শব্দ তৈরি করুন')),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center)),
          ]),
        ),
      );

  Widget _main(BuildContext context) {
    final d = data!;
    final cov = d.coverage(learned);
    final all = d.coverage(List.generate(d.words.length, (i) => i + 1));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold.withOpacity(0.35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${bn(learned.length)} / ${bn(d.words.length)} শব্দ শিখেছেন', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('এই শব্দগুলো জানলে কুরআনের প্রায় ${bn(all.toStringAsFixed(1))}% শব্দ চিনতে পারবেন', style: const TextStyle(color: Brand.gold, fontSize: 12.5, height: 1.5)),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: learned.length / d.words.length, minHeight: 8, backgroundColor: Colors.white24, color: Brand.gold)),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _stat('${bn(cov.toStringAsFixed(1))}%', 'কুরআনের শব্দ'),
            _stat(bn(d.words.length - learned.length), 'বাকি শব্দ'),
            _stat(best == 0 ? '–' : '${bn(best)}/১০', 'সেরা স্কোর'),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      SegmentedButton<int>(
        segments: const [ButtonSegment(value: 0, label: Text('শিখুন')), ButtonSegment(value: 1, label: Text('অনুশীলন')), ButtonSegment(value: 2, label: Text('তালিকা'))],
        selected: {tab},
        onSelectionChanged: (s) => setState(() => tab = s.first),
      ),
      const SizedBox(height: 14),
      if (tab == 0) ..._learn(context, d),
      if (tab == 1) _Practice(data: d, learned: learned, onBest: (s) {
        if (s > best) {
          best = s;
          p!.setInt('wbest', s);
          setState(() {});
        }
      }),
      if (tab == 2) ..._list(context, d),
    ]);
  }

  Widget _stat(String a, String b) => Column(children: [
        Text(a, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
        Text(b, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);

  List<Widget> _learn(BuildContext context, WordData d) {
    final sets = (d.words.length / 50).ceil();
    var list = d.words.sublist(set * 50, min(d.words.length, set * 50 + 50));
    if (hideLearned) list = list.where((w) => !learned.contains(w.rank)).toList();
    if (idx >= list.length) idx = 0;
    final inSet = d.words.sublist(set * 50, min(d.words.length, set * 50 + 50));
    final doneInSet = inSet.where((w) => learned.contains(w.rank)).length;
    return [
      SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (var i = 0; i < sets; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text('${bn(i * 50 + 1)}–${bn(min(d.words.length, i * 50 + 50))}'), selected: set == i, onSelected: (_) => setState(() {
                    set = i;
                    idx = 0;
                    reveal = false;
                  })),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text('সেট ${bn(set + 1)} • শিখেছেন ${bn(doneInSet)}/${bn(inSet.length)}', style: TextStyle(color: context.softText))),
        FilterChip(label: const Text('শেখাগুলো বাদ'), selected: hideLearned, onSelected: (v) => setState(() {
              hideLearned = v;
              idx = 0;
            })),
      ]),
      const SizedBox(height: 10),
      if (list.isEmpty)
        const SizedBox(height: 200, child: EmptyState(Icons.celebration_rounded, 'এই সেটের সব শব্দ শেখা হয়ে গেছে'))
      else
        _card(context, list[idx], idx, list.length),
    ];
  }

  Widget _card(BuildContext context, QWord w, int i, int n) {
    final isL = learned.contains(w.rank);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(26), border: Border.all(color: Brand.gold.withOpacity(0.3))),
      child: Column(children: [
        Row(children: [
          Chip(label: Text('#${bn(w.rank)}')),
          const Spacer(),
          Text('${bn(i + 1)}/${bn(n)}', style: TextStyle(color: context.softText)),
        ]),
        const SizedBox(height: 18),
        Text(w.ar, textDirection: TextDirection.rtl, style: arabicStyle(46)),
        const SizedBox(height: 8),
        Text('কুরআনে ${bn(w.count)} বার এসেছে', style: TextStyle(color: context.softText)),
        const SizedBox(height: 20),
        reveal
            ? Text(w.bn, textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: context.accent))
            : OutlinedButton(onPressed: () => setState(() => reveal = true), child: const Text('অর্থ দেখতে চাপুন')),
        const SizedBox(height: 22),
        Row(children: [
          IconButton.filledTonal(onPressed: i > 0 ? () => setState(() {
                idx = i - 1;
                reveal = false;
              }) : null, icon: const Icon(Icons.chevron_left_rounded)),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: () {
                setState(() {
                  isL ? learned.remove(w.rank) : learned.add(w.rank);
                  _save();
                  if (!isL && i < n - 1 && !hideLearned) idx = i + 1;
                  reveal = false;
                });
              },
              icon: Icon(isL ? Icons.undo_rounded : Icons.check_rounded),
              label: Text(isL ? 'শেখা বাতিল' : 'শিখেছি'),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(onPressed: i < n - 1 ? () => setState(() {
                idx = i + 1;
                reveal = false;
              }) : null, icon: const Icon(Icons.chevron_right_rounded)),
        ]),
      ]),
    );
  }

  List<Widget> _list(BuildContext context, WordData d) {
    final norm = q.trim();
    final ws = d.words.where((w) {
      if (filter == 'শিখেছি' && !learned.contains(w.rank)) return false;
      if (filter == 'বাকি' && learned.contains(w.rank)) return false;
      return norm.isEmpty || w.bn.contains(norm) || w.ar.contains(norm);
    }).toList();
    return [
      TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: 'আরবি শব্দ বা বাংলা অর্থ খুঁজুন...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [for (final f in ['সব', 'শিখেছি', 'বাকি']) ChoiceChip(label: Text(f), selected: filter == f, onSelected: (_) => setState(() => filter = f))]),
      const SizedBox(height: 6),
      Text('${bn(ws.length)}টি শব্দ', style: TextStyle(color: context.softText)),
      const SizedBox(height: 6),
      for (final w in ws)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            onTap: () => setState(() {
              learned.contains(w.rank) ? learned.remove(w.rank) : learned.add(w.rank);
              _save();
            }),
            child: Row(children: [
              CircleAvatar(radius: 17, child: Text(bn(w.rank), style: const TextStyle(fontSize: 12))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(w.bn, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                Text('${bn(w.count)} বার', style: TextStyle(fontSize: 12, color: context.softText)),
              ])),
              Text(w.ar, textDirection: TextDirection.rtl, style: arabicStyle(24)),
              const SizedBox(width: 10),
              Icon(learned.contains(w.rank) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: learned.contains(w.rank) ? Brand.gold : context.softText),
            ]),
          ),
        ),
    ];
  }
}

class _Practice extends StatefulWidget {
  const _Practice({required this.data, required this.learned, required this.onBest});
  final WordData data;
  final Set<int> learned;
  final void Function(int) onBest;
  @override
  State<_Practice> createState() => _PracticeState();
}

class _PracticeState extends State<_Practice> {
  bool arToBn = true;
  int src = 0; // 0=সেট ১.. , -1 = শেখা শব্দ
  int qi = 0, score = 0;
  List<QWord> qs = [];
  List<QWord> opts = [];
  int? picked;
  final _r = Random();

  List<QWord> get _pool {
    final w = widget.data.words;
    if (src < 0) return w.where((x) => widget.learned.contains(x.rank)).toList();
    return w.sublist(src * 50, min(w.length, src * 50 + 50));
  }

  void _start() {
    final pool = _pool.toList()..shuffle(_r);
    qs = pool.take(10).toList();
    qi = 0;
    score = 0;
    _opts();
    setState(() {});
  }

  void _opts() {
    picked = null;
    if (qi >= qs.length) return;
    final all = widget.data.words;
    final o = <QWord>[qs[qi]];
    while (o.length < 4) {
      final c = all[_r.nextInt(all.length)];
      if (o.every((e) => e.rank != c.rank && e.bn != c.bn)) o.add(c);
    }
    o.shuffle(_r);
    opts = o;
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  Widget build(BuildContext context) {
    final sets = (widget.data.words.length / 50).ceil();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: ChoiceChip(label: const Center(child: Text('আরবি → অর্থ')), selected: arToBn, onSelected: (_) { arToBn = true; _start(); })),
        const SizedBox(width: 8),
        Expanded(child: ChoiceChip(label: const Center(child: Text('অর্থ → আরবি')), selected: !arToBn, onSelected: (_) { arToBn = false; _start(); })),
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: 42,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text('শেখা শব্দ (${bn(widget.learned.length)})'), selected: src < 0, onSelected: (_) { src = -1; _start(); })),
          for (var i = 0; i < sets; i++) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text('সেট ${bn(i + 1)}'), selected: src == i, onSelected: (_) { src = i; _start(); })),
        ]),
      ),
      const SizedBox(height: 12),
      if (qs.length < 4)
        const SizedBox(height: 200, child: EmptyState(Icons.school_rounded, 'অনুশীলনের জন্য আগে কিছু শব্দ শিখুন বা একটি সেট বেছে নিন'))
      else if (qi >= qs.length)
        SoftCard(
          child: Column(children: [
            const Icon(Icons.emoji_events_rounded, size: 54, color: Brand.gold),
            const SizedBox(height: 8),
            Text('আপনার স্কোর ${bn(score)}/${bn(qs.length)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () { widget.onBest(score); _start(); }, child: const Text('আবার অনুশীলন')),
          ]),
        )
      else
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(26), border: Border.all(color: Brand.gold.withOpacity(0.3))),
          child: Column(children: [
            Row(children: [Text('প্রশ্ন ${bn(qi + 1)}/${bn(qs.length)}', style: const TextStyle(fontWeight: FontWeight.w800)), const Spacer(), Chip(label: Text('স্কোর ${bn(score)}'))]),
            LinearProgressIndicator(value: qi / qs.length),
            const SizedBox(height: 18),
            Text(arToBn ? 'এই শব্দের অর্থ কী?' : 'এই অর্থের আরবি শব্দ কোনটি?', style: TextStyle(color: context.softText)),
            const SizedBox(height: 10),
            arToBn ? Text(qs[qi].ar, textDirection: TextDirection.rtl, style: arabicStyle(44)) : Text(qs[qi].bn, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            for (final o in opts)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: picked == null ? null : o.rank == qs[qi].rank ? Colors.green.withOpacity(0.55) : picked == o.rank ? Colors.red.withOpacity(0.5) : null,
                    ),
                    onPressed: picked != null ? null : () {
                      setState(() {
                        picked = o.rank;
                        if (o.rank == qs[qi].rank) score++;
                      });
                      Future.delayed(const Duration(milliseconds: 900), () {
                        if (!mounted) return;
                        qi++;
                        if (qi >= qs.length) widget.onBest(score);
                        _opts();
                        setState(() {});
                      });
                    },
                    child: arToBn ? Text(o.bn, style: const TextStyle(fontSize: 16)) : Text(o.ar, textDirection: TextDirection.rtl, style: arabicStyle(26)),
                  ),
                ),
              ),
          ]),
        ),
    ]);
  }
}
