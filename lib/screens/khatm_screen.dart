import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

const _months = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];
String _dt(DateTime d) => '${bn(d.day)} ${_months[d.month - 1]}';
DateTime _day(DateTime x) => DateTime(x.year, x.month, x.day);

/// খতম পরিকল্পনা: দিন বেছে নিলে প্রতিদিনের অংশ (সূরা-আয়াত → সূরা-আয়াত) তারিখসহ ঠিক করে দেয়।
class KhatmScreen extends StatefulWidget {
  const KhatmScreen({super.key});
  @override
  State<KhatmScreen> createState() => _KhatmScreenState();
}

class _KhatmScreenState extends State<KhatmScreen> {
  static const total = 6236; // কুরআনের মোট আয়াত
  SharedPreferences? _p;
  int pick = 30;
  bool afterPrayer = false;

  // সংরক্ষিত পরিকল্পনা
  int days = 0;
  DateTime? start;
  Set<int> done = {};
  int khatmCount = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _p = p;
      khatmCount = p.getInt('khatmCount') ?? 0;
      final s = p.getString('khatmPlan');
      if (s != null) {
        try {
          final j = jsonDecode(s);
          days = j['days'];
          start = DateTime.parse(j['start']);
          done = (j['done'] as List).map((e) => e as int).toSet();
        } catch (_) {}
      }
      if (mounted) setState(() {});
    });
  }

  void _save() {
    if (days == 0) {
      _p!.remove('khatmPlan');
    } else {
      _p!.setString('khatmPlan', jsonEncode({'days': days, 'start': start!.toIso8601String(), 'done': done.toList()}));
    }
    _p!.setInt('khatmCount', khatmCount);
  }

  int _startIdx(int d, int n) => ((d - 1) * total / n).floor();
  int _endIdx(int d, int n) => (d * total / n).floor() - 1;

  (int, int) _locate(int idx) {
    var left = idx;
    for (final s in QuranService.instance.surahs) {
      if (left < s.ayahs) return (s.n, left + 1);
      left -= s.ayahs;
    }
    return (114, 6);
  }

  String _range(int d, int n) {
    final q = QuranService.instance;
    final (s1, a1) = _locate(_startIdx(d, n));
    final (s2, a2) = _locate(_endIdx(d, n));
    return '${q.surah(s1).bn} ${bn(a1)} → ${q.surah(s2).bn} ${bn(a2)}';
  }

  @override
  Widget build(BuildContext context) {
    if (_p == null || QuranService.instance.surahs.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('খতম পরিকল্পনা')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: [
          _hero(context),
          const SizedBox(height: 14),
          if (days == 0) _chooser(context) else ..._plan(context),
          const SizedBox(height: 14),
          const _Fazilat(),
        ],
      ),
    );
  }

  Widget _stat(String a, String b) => Column(children: [
        Text(a, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
        Text(b, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]);

  Widget _hero(BuildContext context) {
    final planned = days > 0;
    final today = _day(DateTime.now());
    final dayNo = planned ? (today.difference(start!).inDays + 1).clamp(1, days) : 0;
    final left = planned ? (days - dayNo + 1) : 0;
    final pct = planned ? (done.length / days * 100).round() : 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold.withOpacity(0.35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_available_rounded, color: Brand.gold, size: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(planned ? 'খতম চলছে • দিন ${bn(dayNo)}/${bn(days)}' : 'নতুন খতম শুরু করুন', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text(planned ? 'শেষ হবে ${_dt(start!.add(Duration(days: days - 1)))} • প্রতিদিন প্রায় ${bn((30 / days).toStringAsFixed(1))} পারা' : 'দিন বেছে নিন — প্রতিদিনের অংশ হিসাব করে দেওয়া হবে', style: const TextStyle(color: Brand.gold, fontSize: 12.5, height: 1.4)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: planned ? done.length / days : 0, minHeight: 8, backgroundColor: Colors.white24, color: Brand.gold)),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _stat(planned ? '${bn(pct)}%' : '–', 'পড়া হয়েছে'),
          _stat(planned ? bn(left) : '–', 'দিন বাকি'),
          _stat(bn(khatmCount), 'মোট খতম'),
        ]),
      ]),
    );
  }

  Widget _chooser(BuildContext context) {
    final end = _day(DateTime.now()).add(Duration(days: pick - 1));
    final per = (total / pick).round();
    return SoftCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('কত দিনে কুরআন খতম করবেন?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final d in const [7, 10, 15, 20, 30, 40, 60, 90])
            ChoiceChip(label: Text('${bn(d)} দিন'), selected: pick == d, onSelected: (_) => setState(() => pick = d)),
          ActionChip(avatar: const Icon(Icons.edit_rounded, size: 16), label: const Text('নিজের দিন'), onPressed: _custom),
        ]),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Brand.gold.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.gold.withOpacity(0.3))),
          child: Text('প্রতিদিন প্রায় ${bn((30 / pick).toStringAsFixed(1))} পারা (গড়ে ${bn(per)}টি আয়াত)\nশুরু আজ, শেষ হবে ${_dt(end)} ইনশাআল্লাহ', style: TextStyle(fontWeight: FontWeight.w700, height: 1.6, color: context.accent)),
        ),
        const SizedBox(height: 10),
        FilterChip(label: const Text('৫ ওয়াক্ত নামাজের পরে ভাগ করে পড়ব'), selected: afterPrayer, onSelected: (v) => setState(() => afterPrayer = v)),
        if (afterPrayer)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('প্রতিদিনের অংশ ৫ ভাগ করলে প্রতি ওয়াক্তে প্রায় ${bn((total / pick / 5).round())}টি আয়াত পড়তে হবে।', style: TextStyle(fontSize: 13, color: context.softText, height: 1.5)),
          ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: () {
              setState(() {
                days = pick;
                start = _day(DateTime.now());
                done = {};
                _save();
              });
            },
            child: const Text('খতম শুরু করুন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
      ]),
    );
  }

  Future<void> _custom() async {
    final c = TextEditingController();
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('কত দিনে খতম করবেন?'),
        content: TextField(controller: c, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(hintText: 'যেমন: ৪৫')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(
            onPressed: () {
              const b = '০১২৩৪৫৬৭৮৯';
              final t = c.text.trim().split('').map((ch) => b.contains(ch) ? '${b.indexOf(ch)}' : ch).join();
              final n = int.tryParse(t);
              if (n != null && n >= 1 && n <= 730) Navigator.pop(ctx, n);
            },
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
    if (v != null) setState(() => pick = v);
  }

  void _toggleDay(int d) {
    setState(() {
      done.contains(d) ? done.remove(d) : done.add(d);
      if (done.length == days) {
        khatmCount++;
        _save();
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('মাশাআল্লাহ! 🎉'),
            content: const Text('আপনার খতম সম্পন্ন হয়েছে। আল্লাহ কবুল করুন।'),
            actions: [
              FilledButton(
                onPressed: () {
                  setState(() {
                    days = 0;
                    start = null;
                    done = {};
                    _save();
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('নতুন খতম'),
              ),
            ],
          ),
        );
      } else {
        _save();
      }
    });
  }

  List<Widget> _plan(BuildContext context) {
    final today = _day(DateTime.now());
    final dayNo = (today.difference(start!).inDays + 1).clamp(1, days);
    final (s1, a1) = _locate(_startIdx(dayNo, days));
    final cnt = _endIdx(dayNo, days) - _startIdx(dayNo, days) + 1;
    final isDone = done.contains(dayNo);
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: context.cardColor, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('আজকের অংশ • দিন ${bn(dayNo)}', style: TextStyle(color: context.accent, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          Text(_range(dayNo, days), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, height: 1.4)),
          Text('প্রায় ${bn((30 / days).toStringAsFixed(1))} পারা • ${bn(cnt)}টি আয়াত', style: TextStyle(color: context.softText)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: FilledButton.tonal(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s1, ayah: a1))), child: const Text('পড়া শুরু করুন'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: () => _toggleDay(dayNo), child: Text(isDone ? 'পড়া হয়েছে ✓' : 'পড়েছি ✓'))),
          ]),
        ]),
      ),
      const SizedBox(height: 14),
      SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('প্রতিদিনের অংশ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
          const SizedBox(height: 8),
          for (var d = 1; d <= days; d++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: d == dayNo ? Brand.gold.withOpacity(0.35) : null, child: Text(bn(d), style: const TextStyle(fontWeight: FontWeight.w800))),
              title: Text(_range(d, days), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
              subtitle: Text('${_dt(start!.add(Duration(days: d - 1)))}${d == dayNo ? ' • আজ' : ''}'),
              trailing: Icon(done.contains(d) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: done.contains(d) ? Brand.gold : context.softText),
              onTap: () => _toggleDay(d),
            ),
          TextButton(
            onPressed: () => setState(() {
              days = 0;
              start = null;
              done = {};
              _save();
            }),
            child: const Text('পরিকল্পনা বাতিল করুন'),
          ),
        ]),
      ),
    ];
  }
}

/// ফজিলত: হাদিসের লেখা অ্যাপ নিজে hadith-api থেকে আনে; বাংলা অংশ কেবল তখনই দেখায় যখন নম্বর মিলে যায়।
class _Fazilat extends StatelessWidget {
  const _Fazilat();

  static const refs = [
    ('ara-bukhari', 'ben-bukhari', 5054, 'সহিহ বুখারী'),
    ('ara-tirmidhi', 'ben-tirmidhi', 2910, 'জামে তিরমিজি'),
  ];

  Future<Map<String, dynamic>?> _one(String ed, int n) async {
    try {
      final d = await QuranService.instance.fetchJsonCached('hdone_${ed}_$n.json', 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/$ed/$n.min.json');
      final l = d['hadiths'] as List;
      return l.isEmpty ? null : Map<String, dynamic>.from(l.first as Map);
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final out = <Map<String, dynamic>>[];
    for (final r in refs) {
      final ar = await _one(r.$1, r.$3);
      if (ar == null) continue;
      final b = await _one(r.$2, r.$3);
      final okBn = b != null && '${b['arabicnumber']}' == '${r.$3}';
      final g = (ar['grades'] as List?)?.map((e) => '${e['grade']}').where((e) => e.isNotEmpty).toSet().join(', ') ?? '';
      out.add({'ar': '${ar['text']}', 'bn': okBn ? '${b['text']}' : '', 'name': r.$4, 'no': r.$3, 'grade': g});
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _load(),
      builder: (context, s) {
        if (!s.hasData || s.data!.isEmpty) return const SizedBox.shrink();
        return SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ফজিলত ও নির্দেশনা', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
            const SizedBox(height: 10),
            for (final h in s.data!)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Brand.gold.withOpacity(0.07), borderRadius: BorderRadius.circular(18), border: Border.all(color: Brand.gold.withOpacity(0.25))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(h['ar'], textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: arabicStyle(19).copyWith(height: 1.9)),
                  if ((h['bn'] as String).isNotEmpty) ...[const SizedBox(height: 8), Text(h['bn'], style: TextStyle(height: 1.65, color: context.softText))],
                  const SizedBox(height: 8),
                  Text('${h['name']} ${bn(h['no'])}${(h['grade'] as String).isNotEmpty ? ' • ${h['grade']}' : ''}', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent, fontSize: 13)),
                ]),
              ),
          ]),
        );
      },
    );
  }
}
