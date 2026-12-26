import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/hijri_util.dart';
import '../core/theme.dart';
import '../services/prayer_service.dart';
import '../services/prefs.dart';
import '../widgets/common.dart';

/// রমজানের সময়সূচী — অ্যাপের নিজস্ব নামাজ-সময় হিসাব থেকে ৩০ দিনের সাহরি ও ইফতার।
class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});
  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  String _dur(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    return '${bn(h.toString().padLeft(2, '0'))}:${bn(m.toString().padLeft(2, '0'))}:${bn(s.toString().padLeft(2, '0'))}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final p = context.watch<PrayerService>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final h = hijriOf(now, s.hijriOffset);
    // রমজান মাস পার হয়ে গেলে পরের হিজরি বছরের রমজান
    final hy = h.hMonth > 9 ? h.hYear + 1 : h.hYear;
    final start = hijriToGregorian(hy, 9, 1, s.hijriOffset);
    if (start == null) {
      return Scaffold(appBar: AppBar(title: const Text('রমজানের সময়সূচী')), body: const EmptyState(Icons.error_outline_rounded, 'তারিখ হিসাব করা যায়নি।'));
    }
    final days = [for (var i = 0; i < 30; i++) start.add(Duration(days: i))];
    final inRamadan = !today.isBefore(start) && today.isBefore(start.add(const Duration(days: 30)));
    final toStart = start.difference(today).inDays;

    String heroTitle, heroSub = '';
    if (inRamadan) {
      final t = p.timesFor(now);
      if (now.isBefore(t.fajr)) {
        heroTitle = 'সাহরি শেষ হতে বাকি';
        heroSub = _dur(t.fajr.difference(now));
      } else if (now.isBefore(t.maghrib)) {
        heroTitle = 'ইফতারের বাকি';
        heroSub = _dur(t.maghrib.difference(now));
      } else {
        final tm = p.timesFor(now.add(const Duration(days: 1)));
        heroTitle = 'আগামীকালের সাহরি শেষ হতে বাকি';
        heroSub = _dur(tm.fajr.difference(now));
      }
    } else {
      heroTitle = 'রমজান শুরু হতে বাকি';
      heroSub = '${bn(toStart)} দিন';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('রমজানের সময়সূচী')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(26)),
          child: Column(children: [
            Text('রমজান ${bn(hy)} হিজরি', style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 6),
            Text(heroTitle, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(heroSub, style: const TextStyle(color: Brand.gold, fontSize: 38, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${p.place} • আনুমানিক শুরু ${bnDate(start)}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        const SectionTitle('৩০ দিনের সাহরি ও ইফতার'),
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(children: [
            Row(children: [
              _c(context, 'রোজা', 1, bold: true),
              _c(context, 'তারিখ', 3, bold: true),
              _c(context, 'সাহরি শেষ', 3, bold: true),
              _c(context, 'ইফতার', 3, bold: true),
            ]),
            const Divider(height: 10),
            for (var i = 0; i < days.length; i++) _row(context, p, i, days[i], days[i] == today),
          ]),
        ),
        const SizedBox(height: 10),
        Text('সময় আপনার সেট করা লোকেশন ও করাচি পদ্ধতিতে হিসাব করা। সাহরি শেষ = ফজরের ওয়াক্ত শুরু; সতর্কতায় কয়েক মিনিট আগে খাওয়া শেষ করুন। রমজানের শুরু চাঁদ দেখার ওপর নির্ভর করে; এক-দুই দিন পার্থক্য হতে পারে (সেটিংসে হিজরি তারিখ সংশোধন আছে)। স্থানীয় মসজিদ বা সরকারি ঘোষণার সময়সূচীই চূড়ান্ত।',
            style: TextStyle(fontSize: 12.5, color: context.softText, height: 1.6)),
      ]),
    );
  }

  Widget _c(BuildContext context, String t, int flex, {bool bold = false, bool hl = false}) => Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(t, textAlign: TextAlign.center, style: TextStyle(fontWeight: bold || hl ? FontWeight.w800 : FontWeight.w500, fontSize: 13, color: hl ? Brand.goldDeep : null)),
        ),
      );

  Widget _row(BuildContext context, PrayerService p, int i, DateTime d, bool isToday) {
    final t = p.timesFor(d);
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: isToday ? Brand.gold.withOpacity(0.18) : null),
      child: Row(children: [
        _c(context, bn(i + 1), 1, hl: isToday),
        _c(context, '${bn(d.day)} ${bnMonths[d.month - 1]}', 3, hl: isToday),
        _c(context, bnTime(t.fajr), 3, hl: isToday),
        _c(context, bnTime(t.maghrib), 3, hl: isToday),
      ]),
    );
  }
}
