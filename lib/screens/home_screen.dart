import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app.dart';
import '../core/bn.dart';
import '../core/hijri_util.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/prayer_service.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'features_screen.dart';
import 'library_screen.dart';
import 'notices_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';
import 'prayer_tracker_screen.dart';
import 'tasbih_screen.dart';
import '../widgets/ayah_image.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final s = context.watch<AppSettings>();
    final homeFeatures = hub.activeFeatures.where((f) => f.onHome).take(8).toList();
    final ann = hub.sub('announcement');
    final jummah = hub.sub('jummah');
    final isFriday = DateTime.now().weekday == DateTime.friday;
    final hadith = hub.todaysHadith();

    return Scaffold(
      drawer: const _AppDrawer(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Header(hub: hub, s: s),
            const SizedBox(height: 12),
            if (ann['enabled'] == true && ((ann['text'] ?? '') as String).isNotEmpty) ...[
              _Announcement(text: ann['text'] as String, url: (ann['url'] ?? '') as String),
              const SizedBox(height: 12),
            ],
            const PrayerHero(),
            const SizedBox(height: 12),
            const _SectionStrip(),
            const SizedBox(height: 12),
            const _SixGrid(),
            const SectionTitle('সর্বশেষ পঠিত'),
            const _LastReadCard(),
            const SizedBox(height: 12),
            const _DailyGoalCard(),
            const SectionTitle('আজকের আয়াত'),
            const _AyahOfDay(),
            if (isFriday && jummah['enabled'] == true) ...[
              const SizedBox(height: 16),
              _JummahCard(title: (jummah['title'] ?? '') as String, text: (jummah['text'] ?? '') as String),
            ],
            SectionTitle(
              'জরুরি আমল ও ফিচারসমূহ',
              trailing: TextButton(
                onPressed: () => appTab.value = 4,
                child: Text('সব দেখুন (${bn(hub.activeFeatures.length)})'),
              ),
            ),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.78,
              children: [for (final f in homeFeatures) FeatureTile(f: f)],
            ),
            if (hadith != null) ...[
              const SectionTitle('আজকের হাদিস'),
              _HadithCard(h: hadith),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.hub, required this.s});
  final RemoteHub hub;
  final AppSettings s;
  @override
  Widget build(BuildContext context) {
    final prayer = context.watch<PrayerService>();
    final unread = hub.notices.where((n) => (n.at?.millisecondsSinceEpoch ?? 0) > s.lastSeenNotice).length;
    return Row(
      children: [
        Builder(
          builder: (ctx) => IconButton.filledTonal(
            onPressed: () => Scaffold.of(ctx).openDrawer(),
            icon: const Icon(Icons.menu_rounded),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('আসসালামু আলাইকুম', style: TextStyle(fontSize: 12, color: context.softText, letterSpacing: .3)),
              Text(AppInfo.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: context.accent)),
              Text(
                '${prayer.place.split(',').first} • ${hijriString(DateTime.now(), s.hijriOffset)}',
                style: TextStyle(fontSize: 12.5, color: context.softText),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'সেটিংস',
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          icon: const Icon(Icons.settings_outlined, size: 28),
        ),
        const SizedBox(width: 4),
        Stack(
          children: [
            IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen())),
              icon: const Icon(Icons.notifications_none_rounded, size: 28),
            ),
            if (unread > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10)),
                  child: Text(bn(unread), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Announcement extends StatelessWidget {
  const _Announcement({required this.text, required this.url});
  final String text, url;
  @override
  Widget build(BuildContext context) => Material(
        color: Brand.gold.withAlpha(40),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: url.isEmpty ? null : () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.campaign_rounded, color: Brand.goldDeep),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: const TextStyle(height: 1.45))),
                if (url.isNotEmpty) const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      );
}

// ------------------------------------------------------------------ হিরো কার্ড
class PrayerHero extends StatefulWidget {
  const PrayerHero({super.key});
  @override
  State<PrayerHero> createState() => _PrayerHeroState();
}

class _PrayerHeroState extends State<PrayerHero> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PrayerService>();
    final s = context.watch<AppSettings>();
    final now = DateTime.now();
    final nx = p.next(now);
    final t = p.today;
    final cur = p.current(now);

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: BoxDecoration(gradient: Brand.heroGradient, border: Border.all(color: Brand.gold.withAlpha(90), width: 1.2)),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: PatternPainter(color: Brand.gold, opacity: 0.10))),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => showLocationSheet(context),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_rounded, color: Brand.gold, size: 16),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(p.locating ? 'লোকেশন খোঁজা হচ্ছে...' : p.place,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen())),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.explore_rounded, color: Brand.gold, size: 14),
                              const SizedBox(width: 4),
                              Text('কিবলা ${bn(p.qiblaDirection.round())}°', style: const TextStyle(color: Colors.white, fontSize: 11.5)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${bnDate(now)} • ${hijriString(now, s.hijriOffset)}', style: const TextStyle(color: Colors.white60, fontSize: 11.5)),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('পরবর্তী ওয়াক্ত', style: const TextStyle(color: Colors.white60, fontSize: 11.5)),
                            Text(prNames[nx.prayer]!, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1)),
                            Row(children: [
                              const Icon(Icons.hourglass_bottom_rounded, color: Brand.gold, size: 14),
                              const SizedBox(width: 4),
                              Text('${bnCountdown(nx.time.difference(now))} বাকি', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5)),
                            ]),
                          ],
                        ),
                      ),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(bnClock(nx.time), style: const TextStyle(color: Brand.gold, fontSize: 32, fontWeight: FontWeight.w800, height: 1.1)),
                        const SizedBox(width: 3),
                        Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(ampm(nx.time), style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700))),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                    decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(child: _MiniTime(icon: Icons.wb_twilight_rounded, label: 'ইফতার', time: t.maghrib)),
                        Container(width: 1, height: 22, color: Colors.white24),
                        Expanded(child: _MiniTime(icon: Icons.nightlight_round, label: 'সাহরি শেষ', time: t.fajr, right: true)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final pr in Pr.values)
                        Expanded(
                          child: _PrayerChip(
                            pr: pr,
                            time: t.of(pr),
                            active: pr == cur,
                            done: s.prayed(now, pr.name),
                            started: !t.of(pr).isAfter(now),
                            onTap: () => s.togglePrayed(now, pr.name),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniTime extends StatelessWidget {
  const _MiniTime({required this.icon, required this.label, required this.time, this.right = false});
  final IconData icon;
  final String label;
  final DateTime time;
  final bool right;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: right ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Icon(icon, color: Brand.gold, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '$label  ', style: const TextStyle(color: Colors.white60, fontSize: 11.5)),
                TextSpan(text: bnTime(time), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
}

class _PrayerChip extends StatelessWidget {
  const _PrayerChip({required this.pr, required this.time, required this.active, required this.done, required this.started, required this.onTap});
  final Pr pr;
  final DateTime time;
  final bool active, done, started;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: started ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              gradient: active ? Brand.goldGradient : null,
              color: active ? null : Colors.white.withAlpha(20),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(prNames[pr]!,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? Brand.night : Colors.white70)),
                const SizedBox(height: 2),
                Text(bnClock(time),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: active ? Brand.night : Colors.white)),
                const SizedBox(height: 3),
                Icon(
                  done ? Icons.check_circle_rounded : (active ? Icons.schedule_rounded : Icons.radio_button_unchecked_rounded),
                  size: 17,
                  color: done ? (active ? Brand.night : Brand.gold) : (active ? Brand.night : Colors.white38),
                ),
              ],
            ),
          ),
        ),
      );
}

// ------------------------------------------------------------------ সর্বশেষ পঠিত
class _LastReadCard extends StatelessWidget {
  const _LastReadCard();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final q = QuranService.instance;
    final has = s.lastSurah > 0;
    final meta = q.surah(has ? s.lastSurah : 1);
    final ayah = has ? s.lastAyah : 1;
    final progress = (ayah / meta.ayahs).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: Brand.heroGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.gold.withOpacity(0.55)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AyahBadge(bn(meta.n), size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('সূরা ${meta.bn}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                    Text('${meta.meccan ? 'মাক্কী' : 'মাদানী'} • ${bn(meta.ayahs)} আয়াত', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              ),
              Text(meta.ar, style: arabicStyle(30, color: Brand.gold).copyWith(height: 1.4)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(has ? 'সর্বশেষ পাঠ: আয়াত ${bn(ayah)}' : 'এখনো পড়া শুরু করেননি', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: meta.n, ayah: has ? ayah : 1))),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(has ? 'চালিয়ে যান' : 'শুরু করুন', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: has ? progress : 0, minHeight: 7, color: Brand.gold, backgroundColor: Colors.white24),
          ),
          if (has) ...[
            const SizedBox(height: 6),
            Text('সূরা অগ্রগতি ${bn((progress * 100).round())}% • আরও ${bn(meta.ayahs - ayah)}টি আয়াত বাকি', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _JummahCard extends StatelessWidget {
  const _JummahCard({required this.title, required this.text});
  final String title, text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(gradient: Brand.goldGradient, borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            const Icon(Icons.mosque_rounded, color: Brand.night, size: 34),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Brand.night, fontWeight: FontWeight.w800, fontSize: 18)),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(color: Brand.night, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _HadithCard extends StatelessWidget {
  const _HadithCard({required this.h});
  final Map<String, dynamic> h;
  @override
  Widget build(BuildContext context) {
    final text = (h['text'] ?? '') as String;
    final source = (h['source'] ?? '') as String;
    final narrator = (h['narrator'] ?? '') as String;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(Icons.format_quote_rounded, size: 38, gold: true),
              const SizedBox(width: 10),
              const Expanded(child: Text('আজকের হাদিস', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              IconButton(
                onPressed: () => Share.share('$text\n— $source\n\n${AppInfo.name}'),
                icon: const Icon(Icons.share_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (narrator.isNotEmpty) Text(narrator, style: TextStyle(color: context.softText, fontSize: 13)),
          const SizedBox(height: 6),
          Text(text, style: const TextStyle(fontSize: 15.5, height: 1.7)),
          if (source.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('সূত্র: $source', style: TextStyle(color: context.accent, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ দৈনিক লক্ষ্য
class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final goal = s.dailyGoal;
    final done = s.todayAyahs;
    final v = goal <= 0 ? 0.0 : (done / goal).clamp(0.0, 1.0);
    final streak = s.streak;
    return SoftCard(
      onTap: () {
        showModalBottomSheet(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('প্রতিদিনের লক্ষ্য (আয়াত)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              for (final g in const [5, 10, 20, 50, 100])
                ListTile(
                  title: Text('${bn(g)} আয়াত'),
                  trailing: g == goal ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
                  onTap: () {
                    s.dailyGoal = g;
                    Navigator.pop(ctx);
                  },
                ),
            ]),
          ),
        );
      },
      child: Row(children: [
        SizedBox(
          width: 62,
          height: 62,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(child: CircularProgressIndicator(value: v, strokeWidth: 6, backgroundColor: context.accent.withOpacity(0.15), color: Brand.gold)),
            Icon(v >= 1 ? Icons.check_rounded : Icons.menu_book_rounded, color: context.accent),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('আজকের তিলাওয়াত', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 2),
            Text(v >= 1 ? 'আলহামদুলিল্লাহ, আজকের লক্ষ্য পূর্ণ' : '${bn(done)} / ${bn(goal)} আয়াত পড়া হয়েছে',
                style: TextStyle(color: context.softText, fontSize: 13)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Brand.gold.withOpacity(0.18), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_fire_department_rounded, color: Brand.gold, size: 18),
              const SizedBox(width: 2),
              Text(bn(streak), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            Text('দিন টানা', style: TextStyle(fontSize: 10.5, color: context.softText)),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ ড্রয়ার
class _AppDrawer extends StatelessWidget {
  const _AppDrawer();
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final s = context.watch<AppSettings>();
    void go(VoidCallback f) {
      Navigator.pop(context);
      f();
    }

    Widget item(IconData i, String t, String sub, VoidCallback f) => ListTile(
          leading: IconBadge(i, size: 40),
          title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
          onTap: () => go(f),
        );

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
            decoration: const BoxDecoration(gradient: Brand.heroGradient),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset('assets/icon/cover.png', width: 64, height: 64, fit: BoxFit.cover),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text(AppInfo.name, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  const Text(AppInfo.credit, style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.local_fire_department_rounded, color: Brand.gold, size: 16),
                    const SizedBox(width: 4),
                    Text('${bn(s.streak)} দিন টানা তিলাওয়াত', style: const TextStyle(color: Brand.gold, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
            ]),
          ),
          item(Icons.settings_rounded, 'সেটিংস', 'ফন্ট, অনুবাদ, আজান ও নোটিফিকেশন', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          item(Icons.nightlight_round, 'দিন / রাত মোড', 'বর্তমান: ${s.themeMode == ThemeMode.system ? 'ফোনের সেটিং' : s.themeMode == ThemeMode.dark ? 'রাত' : 'দিন'}', () {
            s.themeMode = s.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
          }),
          item(Icons.access_time_rounded, 'নামাজের সময়সূচী', 'মাসিক সময়সূচী ও আজান', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerScreen()))),
          item(Icons.notifications_rounded, 'নোটিশ', 'নতুন ঘোষণা', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen()))),
          item(Icons.bookmarks_rounded, 'সংরক্ষিত আয়াত', 'বুকমার্ক করা সব আয়াত', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookmarksScreen()))),
          item(Icons.local_library_rounded, 'ইসলামিক বই', 'পড়ার জন্য বইয়ের সংগ্রহ', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LibraryScreen()))),
          item(Icons.explore_rounded, 'কিবলা', 'কম্পাস', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen()))),
          const Divider(),
          item(Icons.share_rounded, 'অ্যাপ শেয়ার করুন', 'সাদকায়ে জারিয়ার নিয়তে বন্ধুদের পাঠান', () {
            final url = hub.shareLink;
            Share.share('${hub.config['shareText']}${url.isNotEmpty ? '\n$url' : ''}');
          }),
          if (hub.link('playStore').isNotEmpty)
            item(Icons.star_rate_rounded, 'রেটিং দিন', 'প্লে স্টোরে আপনার মতামত', () => launchUrl(Uri.parse(hub.link('playStore')), mode: LaunchMode.externalApplication)),
          if (hub.link('moreApps').isNotEmpty)
            item(Icons.apps_rounded, 'আরও অ্যাপ', 'আমাদের অন্যান্য অ্যাপ', () => launchUrl(Uri.parse(hub.link('moreApps')), mode: LaunchMode.externalApplication)),
          item(Icons.mail_rounded, 'মতামত ও সমস্যা জানান', 'আমাদের লিখুন', () => showFeedbackDialog(context)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ সব সেকশনের ছোট সারি
class _SectionStrip extends StatelessWidget {
  const _SectionStrip();
  static const _secs = [
    ('কুরআন', 'কুরআন', Icons.menu_book_rounded),
    ('নামাজ', 'নামাজ ও পবিত্রতা', Icons.access_time_filled_rounded),
    ('দোয়া ও আমল', 'দোয়া, যিকির ও আমল', Icons.spa_rounded),
    ('হাদিস ও জ্ঞান', 'হাদিস ও ইসলামিক জ্ঞান', Icons.local_library_rounded),
    ('বিশেষ দিন', 'বিশেষ দিন', Icons.event_rounded),
    ('হিসাব', 'হিসাব-নিকাশ', Icons.calculate_rounded),
  ];
  @override
  Widget build(BuildContext context) {
    Widget chip(String label, IconData ic, VoidCallback onTap, {bool strong = false}) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: strong ? Brand.goldGradient : null,
                color: strong ? null : context.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Brand.gold.withOpacity(strong ? 0 : 0.5)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(ic, size: 15, color: strong ? Brand.night : context.accent),
                const SizedBox(width: 5),
                Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: strong ? Brand.night : null)),
              ]),
            ),
          ),
        );
    return SizedBox(
      height: 34,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        chip('সব সেকশন', Icons.apps_rounded, () {
          moreCategory.value = 'সব';
          appTab.value = 4;
        }, strong: true),
        for (final s in _secs)
          chip(s.$1, s.$3, () {
            moreCategory.value = s.$2;
            appTab.value = 4;
          }),
      ]),
    );
  }
}

// ------------------------------------------------------------------ সবচেয়ে প্রয়োজনীয় ছয়টি
class _SixGrid extends StatelessWidget {
  const _SixGrid();
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    void feat(String id) {
      final f = hub.activeFeatures.where((x) => x.id == id);
      if (f.isNotEmpty) {
        openFeature(context, f.first);
      } else {
        appTab.value = 4;
      }
    }

    final cards = <Widget>[
      _BigCard(
        title: 'কুরআন', sub: 'বাংলা অর্থসহ', icon: Icons.menu_book_rounded, watermark: 'القرآن',
        gradient: Brand.goldGradient, fg: Brand.night, glow: true, onTap: () => appTab.value = 1,
      ),
      _BigCard(
        title: 'হাদিস গ্রন্থ', sub: 'বুখারী, মুসলিম ও আরও', icon: Icons.library_books_rounded, watermark: 'الحديث',
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.emerald, Brand.emeraldDeep]), fg: Colors.white, glow: true, onTap: () => appTab.value = 2,
      ),
      _BigCard(
        title: 'তাসবীহ', sub: 'কাউন্টার', icon: Icons.touch_app_rounded, watermark: 'سبحان الله',
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF26375C), Color(0xFF111A2E)]), fg: Colors.white, glow: true, onTap: () => go(const TasbihScreen()),
      ),
      _BigCard(
        title: 'আসমাউল হুসনা', sub: '৯৯ নাম', icon: Icons.star_rounded, watermark: 'الأسماء',
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF8A6420), Color(0xFF3F2C0C)]), fg: Colors.white, glow: true, onTap: () => feat('names99'),
      ),
      _BigCard(title: 'দোয়া সমূহ', sub: 'দৈনন্দিন দোয়া', icon: Icons.volunteer_activism_rounded, onTap: () => feat('duas')),
      _BigCard(title: 'নামাজ ট্র্যাকার', sub: 'ওয়াক্তের হিসাব', icon: Icons.checklist_rounded, onTap: () => go(const PrayerTrackerScreen())),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.62,
      children: cards,
    );
  }
}

class _BigCard extends StatelessWidget {
  const _BigCard({required this.title, required this.sub, required this.icon, required this.onTap, this.gradient, this.fg, this.watermark, this.glow = false});
  final String title, sub;
  final IconData icon;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color? fg;
  final String? watermark;
  final bool glow;
  @override
  Widget build(BuildContext context) {
    final strong = gradient != null;
    final c = fg ?? (context.isDark ? Colors.white : Brand.night);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          color: strong ? null : context.cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Brand.gold.withOpacity(strong ? 0.85 : 0.35), width: strong ? 1.4 : 1),
          boxShadow: [
            BoxShadow(color: (glow ? Brand.gold : Colors.black).withOpacity(glow ? 0.28 : 0.12), blurRadius: glow ? 16 : 8, offset: const Offset(0, 5)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(children: [
            if (watermark != null)
              Positioned(
                left: -6,
                bottom: -14,
                child: Text(watermark!, textDirection: TextDirection.rtl, style: arabicStyle(54, color: c.withOpacity(0.10))),
              ),
            Padding(
              padding: const EdgeInsets.all(13),
              child: Row(children: [
                Container(
                  width: strong ? 50 : 44,
                  height: strong ? 50 : 44,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: strong ? c.withOpacity(0.16) : Brand.gold.withOpacity(0.14), border: Border.all(color: strong ? c.withOpacity(0.45) : Brand.gold.withOpacity(0.5))),
                  child: Icon(icon, size: strong ? 27 : 23, color: strong ? c : context.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: strong ? 16 : 14.5, height: 1.2)),
                    const SizedBox(height: 3),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.withOpacity(0.75), fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ আজকের আয়াত
class _AyahOfDay extends StatelessWidget {
  const _AyahOfDay();

  Future<(int, Ayah)?> _load() async {
    final refs = PrayerService.dailyRefs;
    final now = DateTime.now();
    final day = now.difference(DateTime(now.year, 1, 1)).inDays;
    final r = refs[day % refs.length].split(':');
    final sn = int.parse(r[0]), an = int.parse(r[1]);
    try {
      final list = await QuranService.instance.loadText(sn);
      return (sn, list.firstWhere((a) => a.n == an));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(int, Ayah)?>(
      future: _load(),
      builder: (context, snap) {
        final d = snap.data;
        if (d == null) {
          return SoftCard(child: SizedBox(height: 70, child: Center(child: snap.connectionState == ConnectionState.waiting ? const CircularProgressIndicator() : Text('ইন্টারনেট চালু করলে আজকের আয়াত দেখা যাবে', style: TextStyle(color: context.softText)))));
        }
        final (sn, a) = d;
        final m = QuranService.instance.surah(sn);
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 16),
          decoration: BoxDecoration(
            gradient: Brand.heroGradient,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Brand.gold.withOpacity(0.5)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: Brand.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text('সূরা ${m.bn} • ${bn(sn)}:${bn(a.n)}', style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 13.5))),
              IconButton(
                tooltip: 'ছবি শেয়ার',
                icon: const Icon(Icons.image_rounded, color: Colors.white70, size: 20),
                onPressed: () => showAyahImageSheet(context, surahName: m.bn, surah: sn, ayah: a.n, arabic: a.ar, translation: a.bn),
              ),
              IconButton(
                tooltip: 'সূরায় পড়ুন',
                icon: const Icon(Icons.open_in_new_rounded, color: Colors.white70, size: 20),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: sn, ayah: a.n))),
              ),
            ]),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(width: double.infinity, child: Text(a.ar, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: arabicStyle(25, color: Colors.white).copyWith(height: 2.0))),
            ),
            const SizedBox(height: 8),
            Padding(padding: const EdgeInsets.only(right: 8), child: Text(a.bn, style: const TextStyle(color: Colors.white70, height: 1.7, fontSize: 14.5))),
          ]),
        );
      },
    );
  }
}
