import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

/// খতম পরিকল্পনা: কত দিনে কুরআন শেষ করবেন বেছে নিলে প্রতিদিনের অংশ (সূরা-আয়াত থেকে সূরা-আয়াত) ঠিক করে দেয়।
class KhatmScreen extends StatefulWidget {
  const KhatmScreen({super.key});
  @override
  State<KhatmScreen> createState() => _KhatmScreenState();
}

class _KhatmScreenState extends State<KhatmScreen> {
  SharedPreferences? _p;
  static const total = 6236; // কুরআনের মোট আয়াত

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() => _p = p));
  }

  int get days => _p?.getInt('khatmDays') ?? 0;
  String? get start => _p?.getString('khatmStart');
  List<String> get doneDays => _p?.getStringList('khatmDone') ?? [];

  static DateTime _d(DateTime x) => DateTime(x.year, x.month, x.day);
  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// গ্লোবাল আয়াত ক্রম (০ থেকে) → (সূরা, আয়াত)
  (int, int) _locate(int idx) {
    var left = idx;
    for (final s in QuranService.instance.surahs) {
      if (left < s.ayahs) return (s.n, left + 1);
      left -= s.ayahs;
    }
    return (114, 6);
  }

  Future<void> _choose() async {
    final c = TextEditingController();
    final v = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('কত দিনে খতম করতে চান?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in const [30, 60, 90, 180, 365])
              ActionChip(label: Text('${bn(d)} দিন'), onPressed: () => Navigator.pop(ctx, d)),
          ]),
          const SizedBox(height: 14),
          TextField(
            controller: c,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'নিজের দিন সংখ্যা',
              suffixIcon: IconButton(
                icon: const Icon(Icons.check_rounded),
                onPressed: () {
                  const bnD = '০১২৩৪৫৬৭৮৯';
                  final t = c.text.trim().split('').map((ch) => bnD.contains(ch) ? '${bnD.indexOf(ch)}' : ch).join();
                  final n = int.tryParse(t);
                  if (n != null && n >= 1 && n <= 3650) Navigator.pop(ctx, n);
                },
              ),
            ),
          ),
        ]),
      ),
    );
    if (v != null && _p != null) {
      await _p!.setInt('khatmDays', v);
      await _p!.setString('khatmStart', _d(DateTime.now()).toIso8601String());
      await _p!.setStringList('khatmDone', []);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_p == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final q = QuranService.instance;
    final planned = days > 0 && start != null && q.surahs.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('খতম পরিকল্পনা')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (!planned)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(children: [
                const Icon(Icons.event_available_rounded, size: 72, color: Brand.gold),
                const SizedBox(height: 16),
                const Text('কুরআন খতমের পরিকল্পনা করুন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
                const SizedBox(height: 8),
                Text('দিন বেছে নিলে প্রতিদিন কতটুকু পড়তে হবে অ্যাপ ঠিক করে দেবে।', textAlign: TextAlign.center, style: TextStyle(color: context.softText)),
                const SizedBox(height: 20),
                FilledButton(onPressed: _choose, child: const Text('পরিকল্পনা শুরু করুন')),
              ]),
            )
          else
            ..._plan(context),
        ],
      ),
    );
  }

  List<Widget> _plan(BuildContext context) {
    final startD = DateTime.parse(start!);
    final today = _d(DateTime.now());
    final dayNo = today.difference(startD).inDays + 1;
    final per = (total / days).ceil();
    final done = doneDays.length;
    final finished = dayNo > days;
    final cur = dayNo.clamp(1, days);
    final from = (cur - 1) * per;
    final to = (cur * per - 1).clamp(0, total - 1);
    final (s1, a1) = _locate(from);
    final (s2, a2) = _locate(to);
    final q = QuranService.instance;
    final todayDone = doneDays.contains(_key(today));
    return [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold.withOpacity(0.35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(finished ? 'পরিকল্পনার সময় শেষ' : 'দিন ${bn(cur)} / ${bn(days)}', style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          Text('প্রতিদিন প্রায় ${bn(per)} আয়াত', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: (done / days).clamp(0.0, 1.0), minHeight: 8, backgroundColor: Colors.white24, color: Brand.gold)),
          const SizedBox(height: 6),
          Text('${bn(done)} দিনের লক্ষ্য পূর্ণ', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
        ]),
      ),
      if (!finished) ...[
        const SectionTitle('আজকের অংশ'),
        SoftCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('সূরা ${q.surah(s1).bn} ${bn(a1)} থেকে', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('সূরা ${q.surah(s2).bn} ${bn(a2)} পর্যন্ত', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s1, ayah: a1))),
                  icon: const Icon(Icons.menu_book_rounded),
                  label: const Text('পড়া শুরু করুন'),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: todayDone ? 'টিক সরান' : 'আজকের অংশ সম্পন্ন',
                onPressed: () async {
                  final l = List<String>.from(doneDays);
                  todayDone ? l.remove(_key(today)) : l.add(_key(today));
                  await _p!.setStringList('khatmDone', l);
                  setState(() {});
                },
                icon: Icon(todayDone ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded, color: todayDone ? Brand.gold : null),
              ),
            ]),
          ]),
        ),
      ],
      const SizedBox(height: 16),
      Center(child: TextButton.icon(onPressed: _choose, icon: const Icon(Icons.refresh_rounded), label: const Text('নতুন পরিকল্পনা'))),
    ];
  }
}
