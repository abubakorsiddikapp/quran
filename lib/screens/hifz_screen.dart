import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/audio_controller.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';

/// হিফজ মোড: সূরা ধরে অল্প অল্প করে মুখস্থ, শব্দ লুকিয়ে যাচাই, বারবার শোনা ও রিভিশন।
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key});
  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  SharedPreferences? p;
  Set<String> mem = {}; // "s:a"
  Map<String, String> rev = {}; // "s" → ISO তারিখ
  int tab = 0, surah = 114, from = 1, size = 5;
  List<Ayah> ayahs = [];
  String mode = 'first'; // show, first, hide, tr
  final revealed = <int>{};
  int ayahRep = 3, setRep = 1;
  List<int> seq = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((x) {
      p = x;
      mem = (x.getStringList('hifz') ?? []).toSet();
      try {
        rev = Map<String, String>.from(jsonDecode(x.getString('hifzRev') ?? '{}'));
      } catch (_) {}
      surah = x.getInt('hifzSurah') ?? 114;
      _loadSurah();
    });
  }

  Future<void> _loadSurah() async {
    setState(() => loading = true);
    try {
      ayahs = await QuranService.instance.loadText(surah);
    } catch (_) {
      ayahs = [];
    }
    revealed.clear();
    if (from > ayahs.length) from = 1;
    if (mounted) setState(() => loading = false);
  }

  void _saveMem() => p!.setStringList('hifz', mem.toList());
  void _saveRev() => p!.setString('hifzRev', jsonEncode(rev));
  static String _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).toIso8601String();
  }

  int _memIn(int s) => mem.where((e) => e.startsWith('$s:')).length;
  int get to => min(ayahs.length, from + size - 1);

  Future<void> _play({int? only}) async {
    final c = context.read<AudioController>();
    final st = context.read<AppSettings>();
    if (c.hifz && c.playing) {
      await c.player.pause();
      return;
    }
    try {
      final urls = await QuranService.instance.loadAudio(surah, st.reciter);
      final list = only != null ? [only] : [for (var a = from; a <= to; a++) a];
      final aa = <int>[];
      final uu = <String>[];
      final sets = only != null ? 1 : setRep;
      for (var s = 0; s < sets; s++) {
        for (final a in list) {
          for (var r = 0; r < ayahRep; r++) {
            if (a - 1 < urls.length) {
              aa.add(a);
              uu.add(urls[a - 1]);
            }
          }
        }
      }
      seq = aa;
      await c.playSequence(aa, uu, title: 'সূরা ${QuranService.instance.surah(surah).bn}');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('অডিও আনা যায়নি। ইন্টারনেট দেখুন।')));
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (p == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final q = QuranService.instance;
    final total = mem.length;
    final full = q.surahs.where((s) => _memIn(s.n) == s.ayahs).length;
    final todayRev = rev.values.where((v) => v == _today()).length;
    return Scaffold(
      appBar: AppBar(title: const Text('হিফজ মোড')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold.withOpacity(0.35))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.auto_stories_rounded, color: Brand.gold, size: 36),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${bn(total)} আয়াত মুখস্থ', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                  const Text('ছোট সূরা দিয়ে শুরু করুন — প্রতিদিন অল্প অল্প', style: TextStyle(color: Brand.gold, fontSize: 12.5)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: total / 6236, minHeight: 8, backgroundColor: Colors.white24, color: Brand.gold)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _stat(bn(full), 'সম্পূর্ণ সূরা'),
              _stat(bn(todayRev), 'আজ রিভিশন'),
              _stat('${bn((total / 6236 * 100).toStringAsFixed(1))}%', 'কুরআনের'),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        SegmentedButton<int>(
          segments: const [ButtonSegment(value: 0, label: Text('মুখস্থ করুন')), ButtonSegment(value: 1, label: Text('আমার হিফজ')), ButtonSegment(value: 2, label: Text('রিভিশন'))],
          selected: {tab},
          onSelectionChanged: (s) => setState(() => tab = s.first),
        ),
        const SizedBox(height: 14),
        if (tab == 0) ..._learn(context),
        if (tab == 1) ..._mine(context),
        if (tab == 2) ..._revision(context),
      ]),
    );
  }

  Widget _stat(String a, String b) => Column(children: [
        Text(a, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        Text(b, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);

  Future<void> _pickSurah() async {
    final q = QuranService.instance;
    final s = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (_, i) {
            final m = q.surahs[i];
            return ListTile(
              leading: CircleAvatar(child: Text(bn(m.n), style: const TextStyle(fontSize: 12))),
              title: Text('সূরা ${m.bn}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${bn(m.ayahs)} আয়াত • মুখস্থ ${bn(_memIn(m.n))}'),
              trailing: Text(m.ar, style: arabicStyle(20)),
              onTap: () => Navigator.pop(ctx, m.n),
            );
          },
        ),
      ),
    );
    if (s != null) {
      surah = s;
      from = 1;
      p!.setInt('hifzSurah', s);
      await _loadSurah();
    }
  }

  Future<void> _pickRange() async {
    final a = TextEditingController(text: '$from');
    final b = TextEditingController(text: '$to');
    int? pr(String t) {
      const d = '০১২৩৪৫৬৭৮৯';
      return int.tryParse(t.trim().split('').map((c) => d.contains(c) ? '${d.indexOf(c)}' : c).join());
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('আয়াত বাছুন'),
        content: Row(children: [
          Expanded(child: TextField(controller: a, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'থেকে'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: b, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'পর্যন্ত'))),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ঠিক আছে'))],
      ),
    );
    if (ok == true) {
      final f = pr(a.text), t = pr(b.text);
      if (f != null && t != null && f >= 1 && t >= f && f <= ayahs.length) {
        setState(() {
          from = f;
          size = min(t, ayahs.length) - f + 1;
          revealed.clear();
        });
      }
    }
  }

  void _shift(int dir) => setState(() {
        final n = from + dir * size;
        if (n >= 1 && n <= ayahs.length) {
          from = n;
          revealed.clear();
        }
      });

  List<Widget> _learn(BuildContext context) {
    final q = QuranService.instance;
    final m = q.surah(surah);
    final c = context.watch<AudioController>();
    final playingAyah = (c.hifz && c.playing && c.index >= 0 && c.index < seq.length) ? seq[c.index] : null;
    return [
      SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AyahBadge(bn(m.n), size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('সূরা ${m.bn}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text('আয়াত ${bn(from)}–${bn(to)} • মুখস্থ ${bn(_memIn(surah))}/${bn(m.ayahs)}', style: TextStyle(fontSize: 12.5, color: context.softText)),
              ]),
            ),
            Text(m.ar, style: arabicStyle(24, color: Brand.gold)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            ActionChip(avatar: const Icon(Icons.menu_book_rounded, size: 18), label: const Text('সূরা বদলান'), onPressed: _pickSurah),
            ActionChip(avatar: const Icon(Icons.tune_rounded, size: 18), label: const Text('আয়াত বাছুন'), onPressed: _pickRange),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: from > 1 ? () => _shift(-1) : null, child: const Text('‹ আগের অংশ')),
            TextButton(onPressed: to < ayahs.length ? () => _shift(1) : null, child: const Text('পরের অংশ ›')),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        for (final e in const {'show': 'সব দেখুন', 'first': 'প্রথম শব্দ', 'hide': 'সব লুকানো', 'tr': 'অনুবাদ'}.entries)
          ChoiceChip(label: Text(e.value), selected: mode == e.key, onSelected: (_) => setState(() {
                mode = e.key;
                revealed.clear();
              })),
      ]),
      const SizedBox(height: 10),
      SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('বারবার শুনে মুখস্থ করুন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          Row(children: [
            const SizedBox(width: 78, child: Text('প্রতি আয়াত')),
            Expanded(child: Wrap(spacing: 6, children: [for (final n in const [1, 3, 5, 10]) ChoiceChip(label: Text('${bn(n)} বার'), selected: ayahRep == n, onSelected: (_) => setState(() => ayahRep = n))])),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const SizedBox(width: 78, child: Text('পুরো অংশ')),
            Expanded(child: Wrap(spacing: 6, children: [for (final n in const [1, 3, 5]) ChoiceChip(label: Text('${bn(n)} বার'), selected: setRep == n, onSelected: (_) => setState(() => setRep = n))])),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _play,
              icon: Icon(c.hifz && c.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              label: Text(c.hifz && c.playing ? 'থামান' : 'পুরো অংশ শুনুন'),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
      if (!loading && ayahs.isEmpty) const SizedBox(height: 160, child: EmptyState(Icons.cloud_off_rounded, 'সূরা লোড করা যায়নি। ইন্টারনেট দেখুন।')),
      for (var a = from; a <= to && a <= ayahs.length; a++) _ayahCard(context, ayahs[a - 1], playingAyah == a),
      if (ayahs.isNotEmpty) ...[
        const SizedBox(height: 6),
        FilledButton(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          onPressed: () {
            setState(() {
              for (var a = from; a <= to; a++) {
                mem.add('$surah:$a');
              }
              rev['$surah'] = _today();
              _saveMem();
              _saveRev();
            });
            if (to < ayahs.length) _shift(1);
          },
          child: const Text('এই অংশ মুখস্থ হয়েছে', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      ],
    ];
  }

  Widget _box(double w) => Container(width: w, height: 34, margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3), decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(6)));

  Widget _ayahCard(BuildContext context, Ayah a, bool playing) {
    final key = '$surah:${a.n}';
    final isM = mem.contains(key);
    final shown = mode == 'show' || revealed.contains(a.n);
    final words = a.ar.split(' ').where((w) => w.isNotEmpty).toList();
    Widget body;
    if (mode == 'tr' && !shown) {
      body = Text(a.bn, style: TextStyle(fontSize: 16, height: 1.7, color: context.softText));
    } else if (shown) {
      body = SizedBox(width: double.infinity, child: Text(a.ar, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: arabicStyle(26).copyWith(height: 2.0)));
    } else {
      body = Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (var i = 0; i < words.length; i++)
            if (mode == 'first' && i == 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Text(words[i], style: arabicStyle(26))) else _box(max(34, words[i].length * 8.5)),
        ]),
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: playing ? Brand.gold : Brand.gold.withOpacity(0.2), width: playing ? 2 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AyahBadge(bn(a.n), size: 34),
          const Spacer(),
          if (!shown) TextButton(onPressed: () => setState(() => revealed.add(a.n)), child: const Text('দেখান')) else if (mode != 'show') TextButton(onPressed: () => setState(() => revealed.remove(a.n)), child: const Text('লুকান')),
          IconButton(tooltip: 'এই আয়াত শুনুন', icon: Icon(playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded), onPressed: () => _play(only: a.n)),
          IconButton(
            tooltip: 'মুখস্থ',
            icon: Icon(isM ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: isM ? Brand.gold : null),
            onPressed: () => setState(() {
              isM ? mem.remove(key) : mem.add(key);
              _saveMem();
            }),
          ),
        ]),
        const SizedBox(height: 6),
        Padding(padding: const EdgeInsets.only(right: 6), child: body),
        if (shown && mode != 'tr') Padding(padding: const EdgeInsets.only(top: 8, right: 6), child: Text(a.bn, style: TextStyle(height: 1.65, color: context.softText))),
      ]),
    );
  }

  List<Widget> _mine(BuildContext context) {
    final q = QuranService.instance;
    final list = q.surahs.where((s) => _memIn(s.n) > 0).toList();
    if (list.isEmpty) return const [SizedBox(height: 240, child: EmptyState(Icons.auto_stories_rounded, 'এখনো কিছু মুখস্থ চিহ্নিত করা হয়নি'))];
    return [
      for (final s in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            onTap: () async {
              surah = s.n;
              from = 1;
              tab = 0;
              p!.setInt('hifzSurah', s.n);
              await _loadSurah();
            },
            child: Row(children: [
              AyahBadge(bn(s.n), size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('সূরা ${s.bn}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: _memIn(s.n) / s.ayahs, minHeight: 6)),
                  const SizedBox(height: 4),
                  Text('${bn(_memIn(s.n))}/${bn(s.ayahs)} আয়াত', style: TextStyle(fontSize: 12, color: context.softText)),
                ]),
              ),
              if (_memIn(s.n) == s.ayahs) const Icon(Icons.verified_rounded, color: Brand.gold),
            ]),
          ),
        ),
    ];
  }

  String _ago(String? iso) {
    if (iso == null) return 'এখনো রিভিশন হয়নি';
    final d = DateTime.now().difference(DateTime.parse(iso)).inDays;
    return d == 0 ? 'আজ রিভিশন হয়েছে' : 'শেষ রিভিশন ${bn(d)} দিন আগে';
  }

  List<Widget> _revision(BuildContext context) {
    final q = QuranService.instance;
    final list = q.surahs.where((s) => _memIn(s.n) > 0).toList()
      ..sort((a, b) => (rev['${a.n}'] ?? '').compareTo(rev['${b.n}'] ?? ''));
    if (list.isEmpty) return const [SizedBox(height: 240, child: EmptyState(Icons.refresh_rounded, 'আগে কিছু মুখস্থ করুন, তারপর এখানে রিভিশন করতে পারবেন'))];
    return [
      Text('যে সূরা সবচেয়ে বেশি দিন রিভিশন হয়নি, সেটা আগে দেখানো হচ্ছে।', style: TextStyle(color: context.softText, height: 1.5)),
      const SizedBox(height: 10),
      for (final s in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AyahBadge(bn(s.n), size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('সূরা ${s.bn}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${_ago(rev['${s.n}'])} • মুখস্থ ${bn(_memIn(s.n))}টি', style: TextStyle(fontSize: 12, color: context.softText)),
                  ]),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      surah = s.n;
                      from = 1;
                      mode = 'hide';
                      tab = 0;
                      p!.setInt('hifzSurah', s.n);
                      await _loadSurah();
                    },
                    child: const Text('যাচাই করুন'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => setState(() {
                      rev['${s.n}'] = _today();
                      _saveRev();
                    }),
                    child: const Text('রিভিশন হয়েছে ✓'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
    ];
  }
}
