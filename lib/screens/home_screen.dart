import 'about_screens.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/ads.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app.dart';
import '../core/bn.dart';
import '../services/boot.dart';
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
import 'home_shortcuts.dart';
import 'library_screen.dart';
import 'notices_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';
import 'prayer_tracker_screen.dart';
import 'tasbih_screen.dart';
import '../widgets/ayah_image.dart';
import 'surah_alarm_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final s = context.watch<AppSettings>();
    final ann = hub.sub('announcement');
    final jummah = hub.sub('jummah');
    final isFriday = DateTime.now().weekday == DateTime.friday;
    final hadith = hub.todaysHadith();
    final dark = context.isDark;

    return Scaffold(
      drawer: const _AppDrawer(),
      body: Container(
        decoration: dark
            ? const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0B3A2F), Color(0xFF06150F), Color(0xFF020807)],
                  stops: [0, 0.45, 1],
                ),
              )
            : null,
        child: SafeArea(
          child: Column(
            children: [
              // হেডার সবসময় উপরে স্থির — স্ক্রল হয় না
              Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 8), child: _Header(hub: hub, s: s)),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 20),
                  children: [
                    if (ann['enabled'] == true && ((ann['text'] ?? '') as String).isNotEmpty) ...[
                      _Announcement(text: ann['text'] as String, url: (ann['url'] ?? '') as String),
                      const SizedBox(height: 10),
                    ],
                    const PrayerHero(),
                    const SizedBox(height: 12),
                    const _TwoCards(),
                    const AdSlot(slot: 'home_top'),
                    const SizedBox(height: 10),
                    const HomeShortcuts(top: true),
                    const SizedBox(height: 12),
                    const _LastReadCard(),
                    const AdSlot(slot: 'home_mid'),
                    const SectionTitle('প্রয়োজনীয়'),
                    const HomeShortcuts(top: false),
                    const SectionTitle('আজকের আয়াত'),
                    const _AyahOfDay(),
                    if (isFriday && jummah['enabled'] == true) ...[
                      const SizedBox(height: 16),
                      _JummahCard(title: (jummah['title'] ?? '') as String, text: (jummah['text'] ?? '') as String),
                    ],
                    if (hadith != null) ...[
                      const SectionTitle('আজকের হাদিস'),
                      _HadithCard(h: hadith),
                    ],
                    const AdSlot(slot: 'home_bottom'),
                  ],
                ),
              ),
            ],
          ),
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
    final dark = context.isDark;
    Widget round(IconData icon, VoidCallback onTap, {int badge = 0, String tip = ''}) => Stack(
          clipBehavior: Clip.none,
          children: [
            Tooltip(
              message: tip,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: dark ? const [Color(0xFF1F5E4C), Color(0xFF0F3A2F)] : const [Colors.white, Color(0xFFF1EBDA)]),
                    border: Border.all(color: Brand.gold.withAlpha(dark ? 150 : 130), width: 1),
                  ),
                  child: Icon(icon, size: 19, color: dark ? Brand.gold : Brand.emerald),
                ),
              ),
            ),
            if (badge > 0)
              Positioned(
                right: -3,
                top: -3,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10), border: Border.all(color: dark ? Brand.night : Colors.white, width: 1.5)),
                  child: Text(bn(badge), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
        children: [
          Builder(builder: (ctx) => round(Icons.menu_rounded, () => Scaffold.of(ctx).openDrawer(), tip: 'মেনু')),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ShaderMask(
                  shaderCallback: (r) => LinearGradient(colors: dark ? const [Color(0xFFF6DC8E), Color(0xFFE0AE45)] : const [Color(0xFF0B4D3F), Color(0xFF0E6B57)]).createShader(r),
                  blendMode: BlendMode.srcIn,
                  child: Text(AppInfo.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w900, height: 1.15, color: Colors.white)),
                ),
                const SizedBox(height: 1),
                Row(children: [
                  Icon(Icons.location_on_rounded, size: 13, color: dark ? Brand.gold.withAlpha(230) : Brand.goldDeep),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      prayer.place.split(',').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.softText),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const _GoalButton(),
          const SizedBox(width: 8),
          round(Icons.settings_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())), tip: 'সেটিংস'),
          const SizedBox(width: 8),
          round(Icons.notifications_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen())), badge: unread, tip: 'নোটিশ'),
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
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF17705B), Color(0xFF0B4034), Color(0xFF051F19)]),
          border: Border.all(color: Brand.gold.withAlpha(150), width: 1.3),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Brand.gold.withAlpha(40), blurRadius: 22)],
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: PatternPainter(color: Brand.gold, opacity: 0.10))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(children: [
                            const TextSpan(text: 'পরবর্তী ওয়াক্ত', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                            TextSpan(text: '  •  ${hijriString(now, s.hijriOffset)}', style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w700, fontSize: 11.5)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen())),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white24)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.explore_rounded, color: Brand.gold, size: 15),
                              const SizedBox(width: 4),
                              Text('কিবলা ${bn(p.qiblaDirection.round())}°', style: const TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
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
                TextSpan(text: '$label  ', style: const TextStyle(color: Color(0xFFDCE8E3), fontSize: 11.5)),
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
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              gradient: active ? Brand.goldGradient : null,
              color: active ? null : Colors.white.withAlpha(26),
              borderRadius: BorderRadius.circular(16),
              border: active ? null : Border.all(color: Colors.white.withAlpha(30)),
              boxShadow: active ? [BoxShadow(color: Brand.gold.withAlpha(90), blurRadius: 12)] : null,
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
                  color: done ? (active ? Brand.night : Brand.gold) : (active ? Brand.night : Color(0xFFB8CBC3)),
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
    final dark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Row(children: [
            Container(width: 4, height: 18, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(gradient: Brand.goldGradient, borderRadius: BorderRadius.circular(4))),
            const Text('সর্বশেষ পঠিত', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ]),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: dark ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF154236), Color(0xFF0A2820)]) : null,
            color: dark ? null : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Brand.gold.withOpacity(0.4)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? 0.35 : 0.08), blurRadius: 14, offset: const Offset(0, 5))],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(width: 5, color: Brand.gold),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      AyahBadge(bn(meta.n), size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('সূরা ${meta.bn}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, height: 1.2)),
                          Text('${meta.meccan ? 'মাক্কী' : 'মাদানী'} • ${bn(meta.ayahs)} আয়াত', style: TextStyle(color: context.softText, fontSize: 12)),
                        ]),
                      ),
                      Text(meta.ar, textDirection: TextDirection.rtl, style: arabicStyle(24, color: Brand.gold).copyWith(height: 1.4)),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: Text(has ? 'আয়াত ${bn(ayah)} / ${bn(meta.ayahs)} • ${bn((progress * 100).round())}%' : 'এখনো পড়া শুরু করেননি', style: TextStyle(fontSize: 13, color: context.softText)),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), minimumSize: const Size(0, 38)),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: meta.n, ayah: has ? ayah : 1))),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.arrow_forward_rounded, size: 17),
                          const SizedBox(width: 6),
                          Text(has ? 'চালিয়ে যান' : 'শুরু করুন', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: has ? progress : 0, minHeight: 6, color: Brand.gold, backgroundColor: Brand.gold.withOpacity(0.18)),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ],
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
                onPressed: () => Share.share('$text\n— $source\n\n${AppInfo.shareLine}'),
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
void _showGoalSheet(BuildContext context, AppSettings s) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text('আজকের তিলাওয়াত — প্রতিদিনের লক্ষ্য', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(children: [
            const Icon(Icons.local_fire_department_rounded, color: Brand.gold, size: 18),
            const SizedBox(width: 4),
            Text('টানা ${bn(s.streak)} দিন • আজ ${bn(s.todayAyahs)}/${bn(s.dailyGoal)} আয়াত', style: TextStyle(fontSize: 13, color: ctx.softText)),
          ]),
        ),
        for (final g in const [5, 10, 20, 50, 100])
          ListTile(
            title: Text('${bn(g)} আয়াত'),
            trailing: g == s.dailyGoal ? Icon(Icons.check_circle_rounded, color: ctx.accent) : null,
            onTap: () {
              s.dailyGoal = g;
              Navigator.pop(ctx);
            },
          ),
        ListTile(
          leading: Icon(Icons.edit_rounded, color: ctx.accent),
          title: Text(const [5, 10, 20, 50, 100].contains(s.dailyGoal) ? 'নিজের মতো লিখুন' : 'নিজের লক্ষ্য: ${bn(s.dailyGoal)} আয়াত'),
          trailing: const [5, 10, 20, 50, 100].contains(s.dailyGoal) ? null : Icon(Icons.check_circle_rounded, color: ctx.accent),
          onTap: () {
            Navigator.pop(ctx);
            _askCustomGoal(context, s);
          },
        ),
      ]),
    ),
  );
}

void _askCustomGoal(BuildContext context, AppSettings s) {
  final c = TextEditingController(text: '${s.dailyGoal}');
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('প্রতিদিনের লক্ষ্য লিখুন'),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
        decoration: const InputDecoration(suffixText: 'আয়াত', hintText: 'যেমন: ১৫'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(c.text.trim()) ?? 0;
            if (n >= 1) s.dailyGoal = n;
            Navigator.pop(ctx);
          },
          child: const Text('সংরক্ষণ'),
        ),
      ],
    ),
  );
}

/// হেডারের ওপরের সারিতে আজকের তিলাওয়াতের প্রিমিয়াম বাটন (গোল অগ্রগতি রিং + সংখ্যা)।
class _GoalButton extends StatelessWidget {
  const _GoalButton();
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final goal = s.dailyGoal;
    final done = s.todayAyahs;
    final v = goal <= 0 ? 0.0 : (done / goal).clamp(0.0, 1.0);
    final dark = context.isDark;
    return Tooltip(
      message: 'আজকের তিলাওয়াত',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showGoalSheet(context, s),
        child: Container(
          height: 34,
          padding: const EdgeInsets.fromLTRB(4, 0, 9, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark ? const [Color(0xFF6B5420), Color(0xFF2A2410)] : const [Color(0xFFFFF1CC), Color(0xFFF3DFA2)],
            ),
            border: Border.all(color: Brand.gold.withAlpha(190), width: 1),
            boxShadow: [BoxShadow(color: Brand.gold.withAlpha(dark ? 50 : 40), blurRadius: 8)],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 26,
              height: 26,
              child: Stack(alignment: Alignment.center, children: [
                CircularProgressIndicator(value: v, strokeWidth: 2.6, color: Brand.gold, backgroundColor: (dark ? Colors.white : Colors.black).withAlpha(38)),
                Icon(v >= 1 ? Icons.check_rounded : Icons.menu_book_rounded, size: 13, color: dark ? Brand.gold : Brand.emerald),
              ]),
            ),
            const SizedBox(width: 5),
            Text('${bn(done)}/${bn(goal)}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: dark ? Colors.white : const Color(0xFF4A3708))),
          ]),
        ),
      ),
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
    final prayer = context.watch<PrayerService>();
    void go(VoidCallback f) {
      Navigator.pop(context);
      f();
    }

    final dark = context.isDark;
    Widget item(IconData i, String t, String sub, VoidCallback f, {String? badge}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => go(f),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dark ? Colors.white.withAlpha(14) : Brand.emerald.withAlpha(20),
                      border: Border.all(color: Brand.gold.withAlpha(dark ? 120 : 150)),
                    ),
                    child: Icon(i, size: 22, color: dark ? Brand.gold : Brand.emerald),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      if (sub.isNotEmpty) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: context.softText)),
                    ]),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: Brand.gold, borderRadius: BorderRadius.circular(20)),
                      child: Text(badge, style: const TextStyle(color: Brand.night, fontSize: 11, fontWeight: FontWeight.w900)),
                    )
                  else
                    Icon(Icons.chevron_right_rounded, color: context.softText.withAlpha(150)),
                ]),
              ),
            ),
          ),
        );

    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 20, 6),
          child: Row(children: [
            Container(width: 4, height: 16, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: Brand.gold, borderRadius: BorderRadius.circular(4))),
            Text(t, style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: .3)),
            const SizedBox(width: 10),
            Expanded(child: Container(height: 1, color: Brand.gold.withAlpha(50))),
          ]),
        );

    void openUrl(String u) => launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
    final updateLink = hub.link('playStore').isNotEmpty ? hub.link('playStore') : hub.updateUrl;
    final hasUpdate = hub.latestBuild > Boot.buildNumber;

    return Drawer(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28))),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 54, 20, 22),
            decoration: BoxDecoration(
              gradient: Brand.heroGradient,
              borderRadius: const BorderRadius.only(bottomRight: Radius.circular(34)),
              border: Border(bottom: BorderSide(color: Brand.gold.withAlpha(90))),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.gold, width: 2), boxShadow: [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 16)]),
                  child: ClipOval(child: Image.asset('assets/icon/cover.png', width: 62, height: 62, fit: BoxFit.cover)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text(AppInfo.name, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    const Text(AppInfo.credit, style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(18), borderRadius: BorderRadius.circular(20), border: Border.all(color: Brand.gold.withAlpha(120))),
                  child: Text('সংস্করণ ${bn(Boot.version)}', style: const TextStyle(color: Brand.gold, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withAlpha(18), borderRadius: BorderRadius.circular(20), border: Border.all(color: Brand.gold.withAlpha(120))),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.local_fire_department_rounded, color: Brand.gold, size: 15),
                    const SizedBox(width: 4),
                    Text('${bn(s.streak)} দিন টানা তিলাওয়াত', style: const TextStyle(color: Brand.gold, fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ]),
            ]),
          ),
          head('মূল মেনু'),
          item(Icons.settings_rounded, 'সেটিংস', 'ফন্ট, অনুবাদ, আজান ও নোটিফিকেশন', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
          item(Icons.location_on_rounded, 'লোকেশন', prayer.locating ? 'খোঁজা হচ্ছে...' : prayer.place, () => showLocationSheet(context)),
          item(Icons.nightlight_round, 'দিন / রাত মোড', 'বর্তমান: ${s.themeMode == ThemeMode.system ? 'ফোনের সেটিং' : s.themeMode == ThemeMode.dark ? 'রাত' : 'দিন'}', () {
            s.themeMode = s.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
          }),
          item(Icons.access_time_rounded, 'নামাজের সময়সূচী', 'মাসিক সময়সূচী ও আজান', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerScreen()))),
          item(Icons.alarm_add_rounded, 'সুরা অ্যালার্ম', 'সময় ঠিক করুন, সুরা বাজবে', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SurahAlarmScreen()))),
          item(Icons.notifications_rounded, 'নোটিশ', 'নতুন ঘোষণা', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticesScreen()))),
          item(Icons.bookmarks_rounded, 'সংরক্ষিত আয়াত', 'বুকমার্ক করা সব আয়াত', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookmarksScreen()))),
          item(Icons.local_library_rounded, 'ইসলামিক বই', 'পড়ার জন্য বইয়ের সংগ্রহ', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LibraryScreen()))),
          item(Icons.explore_rounded, 'কিবলা', 'কম্পাস', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaScreen()))),
          head('শেয়ার ও সহায়তা'),
          item(Icons.share_rounded, 'অ্যাপ শেয়ার করুন', 'সাদকায়ে জারিয়ার নিয়তে বন্ধুদের পাঠান', () {
            final url = hub.shareLink;
            Share.share('${hub.config['shareText']}${url.isNotEmpty ? '\n$url' : ''}');
          }),
          if (hub.link('playStore').isNotEmpty) item(Icons.star_rate_rounded, 'রেটিং দিন', 'প্লে স্টোরে ৫ তারা ও মতামত দিন', () => openUrl(hub.link('playStore'))),
          if (updateLink.isNotEmpty)
            item(Icons.system_update_alt_rounded, 'অ্যাপ আপডেট', hasUpdate ? 'নতুন সংস্করণ পাওয়া যাচ্ছে' : 'নতুন সংস্করণ আছে কিনা দেখুন', () => openUrl(updateLink), badge: hasUpdate ? 'নতুন' : null),
          if (hub.link('moreApps').isNotEmpty) item(Icons.apps_rounded, 'আরও অ্যাপস', 'আমাদের অন্যান্য ইসলামিক অ্যাপ', () => openUrl(hub.link('moreApps'))),
          item(Icons.mail_rounded, 'মতামত ও সমস্যা জানান', 'ইমেইলে আমাদের লিখুন', () => showContactSheet(context)),
          head('তথ্য'),
          if (hub.link('privacy').isNotEmpty) item(Icons.privacy_tip_rounded, 'প্রাইভেসি পলিসি', 'আপনার তথ্য কীভাবে সুরক্ষিত', () => openUrl(hub.link('privacy'))),
          item(Icons.info_outline_rounded, 'অ্যাপ সম্পর্কে', 'অ্যাপে কী কী সুবিধা আছে', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen()))),
          item(Icons.groups_rounded, 'ডেভেলপার সম্পর্কে', 'অ্যাপ নির্মাতার পরিচয়', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeveloperScreen()))),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
            child: Text('“তোমাদের মধ্যে সর্বোত্তম সেই ব্যক্তি, যে নিজে কুরআন শেখে ও অন্যকে শেখায়।” — সহীহ বুখারী ৫০২৭',
                textAlign: TextAlign.center, style: TextStyle(color: context.softText, fontSize: 12.5, height: 1.6)),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ কুরআন ও তাসবীহ (স্থির)
class _TwoCards extends StatelessWidget {
  const _TwoCards();
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: _RowCard(title: 'কুরআন', sub: 'বাংলা অর্থসহ', icon: Icons.menu_book_rounded, onTap: () => appTab.value = 1)),
        const SizedBox(width: 10),
        Expanded(child: _RowCard(title: 'তাসবীহ', sub: 'কাউন্টার', icon: Icons.touch_app_rounded, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasbihScreen())))),
      ]);
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.title, required this.sub, required this.icon, required this.onTap});
  final String title, sub;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          gradient: dark ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x4422594A), Color(0x1A0D1B16)]) : null,
          color: dark ? null : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Brand.gold.withOpacity(0.45)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? 0.35 : 0.08), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? Colors.black.withOpacity(0.35) : Brand.emerald.withOpacity(0.08), border: Border.all(color: Brand.gold.withOpacity(0.6))),
            child: Icon(icon, size: 24, color: dark ? Brand.gold : Brand.emerald),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, height: 1.2)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.softText)),
            ]),
          ),
        ]),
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
