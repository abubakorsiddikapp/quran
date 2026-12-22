import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// নামাজ ট্র্যাকার: প্রতিদিনের পাঁচ ওয়াক্ত টিক দিয়ে রাখা, শেষ ৭ দিন ও ৩০ দিনের হিসাব। শুধু ফোনে জমা থাকে।
class PrayerTrackerScreen extends StatefulWidget {
  const PrayerTrackerScreen({super.key});
  @override
  State<PrayerTrackerScreen> createState() => _PrayerTrackerScreenState();
}

class _PrayerTrackerScreenState extends State<PrayerTrackerScreen> {
  static const names = ['ফজর', 'যোহর', 'আসর', 'মাগরিব', 'এশা'];
  SharedPreferences? _p;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() => _p = p));
  }

  static String _k(DateTime d) => 'pt_${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  String _bits(DateTime d) => _p?.getString(_k(d)) ?? '00000';
  int _count(DateTime d) => _bits(d).split('').where((c) => c == '1').length;

  void _toggle(DateTime d, int i) {
    final b = _bits(d).split('');
    b[i] = b[i] == '1' ? '0' : '1';
    _p!.setString(_k(d), b.join());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_p == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var done30 = 0;
    for (var i = 0; i < 30; i++) {
      done30 += _count(today.subtract(Duration(days: i)));
    }
    final pct = (done30 / 150 * 100).round();
    final week = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    const wd = ['সোম', 'মঙ্গল', 'বুধ', 'বৃহ.', 'শুক্র', 'শনি', 'রবি'];
    return Scaffold(
      appBar: AppBar(title: const Text('নামাজ ট্র্যাকার')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(24), border: Border.all(color: Brand.gold.withOpacity(0.35))),
            child: Row(children: [
              SizedBox(
                width: 70,
                height: 70,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox.expand(child: CircularProgressIndicator(value: (done30 / 150).clamp(0.0, 1.0), strokeWidth: 7, backgroundColor: Colors.white24, color: Brand.gold)),
                  Text('${bn(pct)}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('শেষ ৩০ দিন', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('১৫০ ওয়াক্তের মধ্যে ${bn(done30)} ওয়াক্ত আদায়', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
              ),
            ]),
          ),
          const SectionTitle('আজকের নামাজ'),
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                onTap: () => _toggle(today, i),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: IconBadge(_bits(today)[i] == '1' ? Icons.check_rounded : Icons.access_time_rounded, size: 40),
                  title: Text(names[i], style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: Checkbox(value: _bits(today)[i] == '1', onChanged: (_) => _toggle(today, i), activeColor: Brand.gold, checkColor: Brand.night),
                ),
              ),
            ),
          const SectionTitle('শেষ ৭ দিন'),
          SoftCard(
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (final d in week)
                Column(children: [
                  Text(wd[d.weekday - 1], style: TextStyle(fontSize: 11, color: context.softText)),
                  const SizedBox(height: 6),
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _count(d) == 5 ? Brand.gold : Brand.gold.withOpacity(_count(d) / 5 * 0.45 + 0.05),
                      border: d == today ? Border.all(color: context.accent, width: 2) : null,
                    ),
                    child: Text(bn(_count(d)), style: TextStyle(fontWeight: FontWeight.w800, color: _count(d) == 5 ? Brand.night : null)),
                  ),
                ]),
            ]),
          ),
        ],
      ),
    );
  }
}
