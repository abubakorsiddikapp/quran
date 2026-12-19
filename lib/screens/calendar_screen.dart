import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/hijri_util.dart';
import '../core/theme.dart';
import '../services/prefs.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final hub = context.watch<RemoteHub>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final h = hijriOf(now, s.hijriOffset);

    // আসন্ন বিশেষ দিন (এডমিন প্যানেল থেকে যোগ করা)
    final upcoming = <MapEntry<DateTime, Map<String, dynamic>>>[];
    for (final d in hub.islamicDays) {
      final m = ((d['hijriMonth'] ?? 0) as num).toInt();
      final day = ((d['hijriDay'] ?? 0) as num).toInt();
      if (m < 1 || m > 12 || day < 1 || day > 30) continue;
      for (final y in [h.hYear, h.hYear + 1]) {
        final g = hijriToGregorian(y, m, day, s.hijriOffset);
        if (g != null && !g.isBefore(today)) {
          upcoming.add(MapEntry(g, d));
          break;
        }
      }
    }
    upcoming.sort((a, b) => a.key.compareTo(b.key));

    return Scaffold(
      appBar: AppBar(title: const Text('ক্যালেন্ডার')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(26)),
            child: Column(
              children: [
                Text(bn(h.hDay), style: const TextStyle(color: Brand.gold, fontSize: 56, fontWeight: FontWeight.w800, height: 1.1)),
                Text('${hijriMonthsBn[h.hMonth - 1]} ${bn(h.hYear)} হিজরি', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(bnDate(now), style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SectionTitle('আসন্ন বিশেষ দিন'),
          if (upcoming.isEmpty)
            const SizedBox(height: 160, child: EmptyState(Icons.event_note_rounded, 'বিশেষ দিনের তালিকা শীঘ্রই যুক্ত হবে।'))
          else
            for (final e in upcoming)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  child: Row(
                    children: [
                      AyahBadge(bn(e.key.day), size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((e.value['name'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            Text('${bnWeekdays[e.key.weekday - 1]}, ${bn(e.key.day)} ${bnMonths[e.key.month - 1]} ${bn(e.key.year)} • আর ${bn(e.key.difference(today).inDays)} দিন',
                                style: TextStyle(color: context.softText, fontSize: 12.5)),
                            if (((e.value['note'] ?? '') as String).isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(e.value['note'] as String, style: const TextStyle(height: 1.5)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          Text('চাঁদ দেখার উপর নির্ভর করে তারিখ ১ দিন এদিক-ওদিক হতে পারে। সেটিংস থেকে হিজরি তারিখ সংশোধন করুন।',
              style: TextStyle(color: context.softText, fontSize: 12.5, height: 1.6)),
        ],
      ),
    );
  }
}
