import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/hijri_util.dart';
import '../core/theme.dart';
import '../services/prefs.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

class _Sp {
  const _Sp(this.m, this.d, this.name, this.note);
  final int m, d;
  final String name, note;
}

const _special = [
  _Sp(1, 1, 'ইসলামি নববর্ষ', 'হিজরি বছরের প্রথম দিন।'),
  _Sp(1, 10, 'আশুরা', 'এ দিনে রোজা রাখা সুন্নত (সঙ্গে ৯ বা ১১ তারিখ)।'),
  _Sp(3, 12, 'রবিউল আউয়ালের ১২ তারিখ', 'নবীজি ﷺ-এর জন্ম ও ওফাতের প্রসিদ্ধ তারিখ; তারিখ নিয়ে মতভেদ আছে।'),
  _Sp(7, 27, 'ইসরা-মিরাজ (প্রসিদ্ধ)', 'নির্দিষ্ট তারিখ নিয়ে মতভেদ আছে।'),
  _Sp(8, 15, 'শবে বরাত (প্রচলিত)', 'এ বিষয়ে আলেমদের মতভেদ আছে; নির্ভরযোগ্য আলেমের কাছে জানুন।'),
  _Sp(9, 1, 'রমজানের শুরু', 'চাঁদ দেখার ওপর নির্ভরশীল।'),
  _Sp(9, 27, 'লাইলাতুল কদর (সম্ভাব্য)', 'শেষ দশকের বিজোড় রাতগুলোতে খুঁজুন।'),
  _Sp(10, 1, 'ঈদুল ফিতর', 'ঈদের নামাজের আগে ফিতরা আদায় করুন।'),
  _Sp(12, 9, 'আরাফার দিন', 'হাজিদের অবস্থানের দিন; অন্যদের জন্য রোজা সুন্নত।'),
  _Sp(12, 10, 'ঈদুল আযহা', 'কুরবানির দিন (১০–১২ জিলহজ)।'),
];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  late DateTime _sel;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _month = DateTime(n.year, n.month);
    _sel = DateTime(n.year, n.month, n.day);
  }

  /// নির্দিষ্ট দিনের বিশেষ দিনগুলো (বিল্ট-ইন + এডমিন)
  List<String> _marks(DateTime d, int off, RemoteHub hub) {
    final h = hijriOf(d, off);
    final out = <String>[];
    for (final s in _special) {
      if (s.m == h.hMonth && s.d == h.hDay) out.add('${s.name} — ${s.note}');
    }
    for (final a in hub.islamicDays) {
      final m = ((a['hijriMonth'] ?? 0) as num).toInt();
      final dd = ((a['hijriDay'] ?? 0) as num).toInt();
      if (m == h.hMonth && dd == h.hDay && '${a['name'] ?? ''}'.isNotEmpty) {
        out.add('${a['name']}${'${a['note'] ?? ''}'.isNotEmpty ? ' — ${a['note']}' : ''}');
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final hub = context.watch<RemoteHub>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final h = hijriOf(now, s.hijriOffset);
    final off = s.hijriOffset;

    // আসন্ন বিশেষ দিন (বিল্ট-ইন + এডমিন প্যানেল)
    final upcoming = <MapEntry<DateTime, String>>[];
    void addUp(int m, int day, String name) {
      for (final y in [h.hYear, h.hYear + 1]) {
        final g = hijriToGregorian(y, m, day, off);
        if (g != null && !g.isBefore(today)) {
          upcoming.add(MapEntry(g, name));
          break;
        }
      }
    }

    for (final sp in _special) {
      addUp(sp.m, sp.d, sp.name);
    }
    for (final d in hub.islamicDays) {
      final m = ((d['hijriMonth'] ?? 0) as num).toInt();
      final day = ((d['hijriDay'] ?? 0) as num).toInt();
      if (m < 1 || m > 12 || day < 1 || day > 30) continue;
      if ('${d['name'] ?? ''}'.isEmpty) continue;
      addUp(m, day, '${d['name']}');
    }
    upcoming.sort((a, b) => a.key.compareTo(b.key));

    // মাসের গ্রিড
    final first = DateTime(_month.year, _month.month, 1);
    final daysIn = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday % 7; // রবিবার শুরু
    final cells = <DateTime?>[for (var i = 0; i < lead; i++) null, for (var d = 1; d <= daysIn; d++) DateTime(_month.year, _month.month, d)];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final hFirst = hijriOf(first, off);
    final hLast = hijriOf(DateTime(_month.year, _month.month, daysIn), off);
    final hRange = hFirst.hMonth == hLast.hMonth ? '${hijriMonthsBn[hFirst.hMonth - 1]} ${bn(hFirst.hYear)}' : '${hijriMonthsBn[hFirst.hMonth - 1]}–${hijriMonthsBn[hLast.hMonth - 1]} ${bn(hLast.hYear)}';
    final selMarks = _marks(_sel, off, hub);
    const wd = ['রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহ', 'শুক্র', 'শনি'];

    return Scaffold(
      appBar: AppBar(title: const Text('ক্যালেন্ডার')),
      bottomNavigationBar: const AdSlot(slot: 'calendar_bottom', sticky: true, safeBottom: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(26)),
            child: Column(children: [
              Text(bn(h.hDay), style: const TextStyle(color: Brand.gold, fontSize: 56, fontWeight: FontWeight.w800, height: 1.1)),
              Text('${hijriMonthsBn[h.hMonth - 1]} ${bn(h.hYear)} হিজরি', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(bnDate(now), style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 14),
          SoftCard(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(children: [
              Row(children: [
                IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left_rounded)),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _month = DateTime(now.year, now.month);
                      _sel = today;
                    }),
                    child: Column(children: [
                      Text('${bnMonths[_month.month - 1]} ${bn(_month.year)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      Text(hRange, style: TextStyle(fontSize: 12, color: context.softText)),
                    ]),
                  ),
                ),
                IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right_rounded)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                for (var i = 0; i < 7; i++) Expanded(child: Center(child: Text(wd[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: i == 5 ? Brand.goldDeep : context.softText)))),
              ]),
              const SizedBox(height: 4),
              for (var r = 0; r < cells.length ~/ 7; r++)
                Row(children: [
                  for (var c = 0; c < 7; c++) Expanded(child: _cell(context, cells[r * 7 + c], today, off, hub)),
                ]),
            ]),
          ),
          const SizedBox(height: 10),
          SoftCard(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(bnDate(_sel), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
              const SizedBox(height: 4),
              Text('${hijriString(_sel, off)} হিজরি', style: TextStyle(color: context.softText, fontSize: 12.5)),
              if (selMarks.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final m in selMarks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.star_rounded, size: 16, color: Brand.goldDeep)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(m, style: const TextStyle(height: 1.5))),
                    ]),
                  ),
              ],
            ]),
          ),
          const SectionTitle('আসন্ন বিশেষ দিন'),
          for (final e in upcoming.take(8))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: Row(children: [
                  AyahBadge(bn(e.key.day), size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('${bnWeekdays[e.key.weekday - 1]}, ${bn(e.key.day)} ${bnMonths[e.key.month - 1]} ${bn(e.key.year)} • ${e.key.difference(today).inDays == 0 ? 'আজ' : 'আর ${bn(e.key.difference(today).inDays)} দিন'}',
                          style: TextStyle(color: context.softText, fontSize: 12.5)),
                    ]),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Text('হিজরি তারিখ চাঁদ দেখার ওপর নির্ভর করে, তাই ১–২ দিন এদিক-ওদিক হতে পারে (সেটিংস থেকে সংশোধন করুন)।',
              style: TextStyle(color: context.softText, fontSize: 12.5, height: 1.6)),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, DateTime? d, DateTime today, int off, RemoteHub hub) {
    if (d == null) return const SizedBox(height: 52);
    final isToday = d == today;
    final isSel = d == _sel;
    final mark = _marks(d, off, hub).isNotEmpty;
    final hd = hijriOf(d, off);
    final fri = d.weekday == DateTime.friday;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _sel = d),
      child: Container(
        height: 52,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSel ? Brand.gold.withOpacity(0.30) : (isToday ? Brand.gold.withOpacity(0.14) : null),
          border: isToday ? Border.all(color: Brand.goldDeep, width: 1.4) : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(bn(d.day), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: fri ? Brand.goldDeep : null)),
          Text(bn(hd.hDay), style: TextStyle(fontSize: 10.5, color: context.softText)),
          SizedBox(height: 5, child: mark ? const Icon(Icons.circle, size: 5, color: Brand.goldDeep) : null),
        ]),
      ),
    );
  }
}
