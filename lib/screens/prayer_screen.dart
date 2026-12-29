import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/districts.dart';
import '../services/prayer_service.dart';
import '../services/prefs.dart';
import '../widgets/common.dart';

void showLocationSheet(BuildContext context) {
  final p = context.read<PrayerService>();
  final s = context.read<AppSettings>();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
        children: [
          const Text('লোকেশন নির্বাচন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              s.autoLocation = true;
              p.refreshLocation();
              Navigator.pop(ctx);
            },
            icon: const Icon(Icons.my_location_rounded),
            label: const Text('আমার বর্তমান লোকেশন (GPS)'),
          ),
          const SizedBox(height: 16),
          Text('অথবা জেলা বেছে নিন', style: TextStyle(color: ctx.softText)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final d in districts)
                ActionChip(
                  label: Text(d.bn),
                  onPressed: () {
                    p.setDistrict(d);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 2, vsync: this);
  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PrayerService>();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('নামাজের সময়'),
            InkWell(
              onTap: () => showLocationSheet(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_rounded, size: 14, color: context.accent),
                  const SizedBox(width: 4),
                  Text(p.place, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: context.softText)),
                  Icon(Icons.arrow_drop_down_rounded, size: 18, color: context.softText),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AdSlot(slot: 'prayer_bottom', sticky: true, safeBottom: true),
      body: Column(
        children: [
          TabBar(controller: _tab, dividerColor: Colors.transparent, tabs: const [Tab(text: 'দৈনিক'), Tab(text: 'মাসিক সময়সূচি')]),
          Expanded(
            child: TabBarView(controller: _tab, children: [_Daily(p: p), _Monthly(p: p)]),
          ),
        ],
      ),
    );
  }
}

class _Daily extends StatelessWidget {
  const _Daily({required this.p});
  final PrayerService p;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final t = p.today;
    final cur = p.current();
    final rows = <Widget>[];
    for (final pr in Pr.values) {
      final active = pr == cur;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: SoftCard(
          accentLeft: active,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              IconBadge(active ? Icons.access_time_filled_rounded : Icons.access_time_rounded, size: 40, gold: active),
              const SizedBox(width: 12),
              Expanded(child: Text(prNames[pr]!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              Text(bnTime(t.of(pr)), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: active ? Brand.goldDeep : null)),
              IconButton(
                tooltip: 'আজানের নোটিফিকেশন',
                onPressed: () {
                  s.setNotifyFor(pr.name, !s.notifyFor(pr.name));
                  p.scheduleAll();
                },
                icon: Icon(s.notifyFor(pr.name) ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                    color: s.notifyFor(pr.name) ? context.accent : context.softText),
              ),
            ],
          ),
        ),
      ));
    }

    final sr = t.sunrise;
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
      children: [
        ...rows,
        SectionTitle('অন্যান্য সময়'),
        SoftCard(
          child: Column(
            children: [
              _line('সূর্যোদয়', bnTime(sr)),
              const Divider(),
              _line('সাহরি শেষ', bnTime(t.fajr)),
              const Divider(),
              _line('ইফতার', bnTime(t.maghrib)),
              const Divider(),
              _line('ইশরাকের শুরু (আনুমানিক)', bnTime(sr.add(const Duration(minutes: 15)))),
            ],
          ),
        ),
        const SectionTitle('নামাজের নিষিদ্ধ সময় (আনুমানিক)'),
        SoftCard(
          child: Column(
            children: [
              _line('সূর্যোদয়ের সময়', '${bnClock(sr)} – ${bnClock(sr.add(const Duration(minutes: 15)))}'),
              const Divider(),
              _line('ঠিক দুপুর (যাওয়াল)', '${bnClock(t.dhuhr.subtract(const Duration(minutes: 6)))} – ${bnClock(t.dhuhr)}'),
              const Divider(),
              _line('সূর্যাস্তের সময়', '${bnClock(t.maghrib.subtract(const Duration(minutes: 15)))} – ${bnClock(t.maghrib)}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'হিসাব পদ্ধতি: করাচি • আসর: ${s.asrHanafi ? 'হানাফী' : 'শাফিয়ী'}। স্থানীয় মসজিদের সময়ের সাথে মিলিয়ে নিন; পার্থক্য হলে স্থানীয় সময়কে প্রাধান্য দিন।',
          style: TextStyle(color: context.softText, fontSize: 12.5, height: 1.6),
        ),
      ],
    );
  }

  Widget _line(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(a)),
            Text(b, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _Monthly extends StatelessWidget {
  const _Monthly({required this.p});
  final PrayerService p;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month + 1, 0).day;
    Widget cell(String t, {bool head = false, bool hi = false}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(t,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, fontWeight: head || hi ? FontWeight.w800 : FontWeight.w500, color: hi ? Brand.goldDeep : null)),
          ),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text('${bnMonths[now.month - 1]} ${bn(now.year)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Container(
          color: Brand.emerald,
          child: Row(children: [
            for (final h in ['তারিখ', 'ফজর', 'সূর্যোদয়', 'জোহর', 'আসর', 'মাগরিব', 'এশা'])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(h, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        ),
        for (var d = 1; d <= days; d++)
          Builder(builder: (_) {
            final date = DateTime(now.year, now.month, d);
            final t = p.timesFor(date);
            final isToday = d == now.day;
            return Container(
              color: isToday ? Brand.gold.withAlpha(50) : (d.isEven ? context.cardColor : Colors.transparent),
              child: Row(children: [
                cell(bn(d), hi: isToday),
                cell(bnClock(t.fajr), hi: isToday),
                cell(bnClock(t.sunrise), hi: isToday),
                cell(bnClock(t.dhuhr), hi: isToday),
                cell(bnClock(t.asr), hi: isToday),
                cell(bnClock(t.maghrib), hi: isToday),
                cell(bnClock(t.isha), hi: isToday),
              ]),
            );
          }),
      ],
    );
  }
}
