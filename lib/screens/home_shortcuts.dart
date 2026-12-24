import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../app.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/remote.dart';
import 'features_screen.dart';
import 'khatm_screen.dart';
import 'library_screen.dart';
import 'namaz_shikkha_screen.dart';
import 'prayer_tracker_screen.dart';
import 'reader_screen.dart';
import 'tasbih_screen.dart';
import 'topics_screen.dart';
import 'hifz_screen.dart';
import 'bookmarks_screen.dart';
import 'mirath_screen.dart';
import 'words_screen.dart';

/// হোমের ঘুরে-চলা শর্টকাটের একটি কার্ড
class _Sc {
  const _Sc(this.id, this.title, this.sub, this.icon, this.open);
  final String id, title, sub;
  final IconData icon;
  final void Function(BuildContext, RemoteHub) open;
}

void _go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

/// এডমিন ফিচার (আইডি ধরে) থাকলে সেটা খোলে, না থাকলে "আরও" ট্যাবে নেয়।
void _feat(BuildContext c, RemoteHub hub, String id) {
  final f = hub.activeFeatures.where((x) => x.id == id);
  if (f.isNotEmpty) {
    openFeature(c, f.first);
  } else {
    appTab.value = 4;
  }
}

final List<_Sc> _catalog = [
  _Sc('hadith', 'হাদিস গ্রন্থ', 'বুখারী, মুসলিম ও আরও', Icons.library_books_rounded, (c, h) => appTab.value = 2),
  _Sc('names99', 'আসমাউল হুসনা', '৯৯ নাম', Icons.star_rounded, (c, h) => _feat(c, h, 'names99')),
  _Sc('duas', 'দোয়া সমূহ', 'দৈনন্দিন দোয়া', Icons.volunteer_activism_rounded, (c, h) => _feat(c, h, 'duas')),
  _Sc('khatm', 'খতম পরিকল্পনা', 'দিনের ভাগ', Icons.event_available_rounded, (c, h) => _go(c, const KhatmScreen())),
  _Sc('namaz_shikkha', 'নামাজ শিক্ষা', 'নামাজ শেখার পাঠ', Icons.school_rounded, (c, h) => _go(c, const NamazShikkhaScreen())),
  _Sc('library', 'ইসলামিক বই', 'বইয়ের সংগ্রহ', Icons.local_library_rounded, (c, h) => _go(c, const LibraryScreen())),
  _Sc('ayatul_kursi', 'আয়াতুল কুরসি', 'সূরা বাকারা ২:২৫৫', Icons.shield_rounded, (c, h) => _go(c, const ReaderScreen(surah: 2, ayah: 255))),
  _Sc('words', 'কুরআনের অনুবাদ শিখি', '৩০০ শব্দে কুরআন', Icons.translate_rounded, (c, h) => _go(c, const WordsScreen())),
  // এডমিন চাইলে এগুলোও যোগ করতে পারবে
  _Sc('tasbih', 'তাসবীহ', 'কাউন্টার', Icons.touch_app_rounded, (c, h) => _go(c, const TasbihScreen())),
  _Sc('tracker', 'নামাজ ট্র্যাকার', 'ওয়াক্তের হিসাব', Icons.checklist_rounded, (c, h) => _go(c, const PrayerTrackerScreen())),
  _Sc('topics', 'বিষয়ভিত্তিক আয়াত', 'বিষয় ধরে পড়ুন', Icons.category_rounded, (c, h) => _go(c, const TopicsScreen())),
  _Sc('hifz', 'হিফজ মোড', 'মুখস্থ ও রিভিশন', Icons.auto_stories_rounded, (c, h) => _go(c, const HifzScreen())),
  _Sc('bookmarks', 'সংরক্ষিত আয়াত', 'বুকমার্ক', Icons.bookmarks_rounded, (c, h) => _go(c, const BookmarksScreen())),
  _Sc('mirath', 'মীরাস ক্যালকুলেটর', 'উত্তরাধিকার হিসাব', Icons.balance_rounded, (c, h) => _go(c, const MirathScreen())),
  _Sc('qibla', 'কিবলা', 'কম্পাস', Icons.explore_rounded, (c, h) => _feat(c, h, 'qibla')),
  _Sc('prayer_times', 'নামাজের সময়', 'দৈনিক ও মাসিক', Icons.access_time_rounded, (c, h) => _feat(c, h, 'prayer_times')),
  _Sc('calendar', 'ক্যালেন্ডার', 'হিজরি ও বাংলা', Icons.calendar_month_rounded, (c, h) => _feat(c, h, 'calendar')),
  _Sc('zakat', 'যাকাত হিসাব', 'হিসাব করুন', Icons.calculate_rounded, (c, h) => _feat(c, h, 'zakat')),
];

/// ঘুরে-চলা কার্ডের তালিকা: এডমিনের নির্বাচিত আইডি (ক্রম ধরে) + এডমিনের নিজের বানানো "হোমে দেখান" ফিচার।
List<_Sc> _shortcuts(RemoteHub hub) {
  final raw = hub.config['homeShortcuts'];
  final ids = raw is List ? [for (final e in raw) '$e'] : <String>[];
  final out = <_Sc>[];
  for (final id in ids) {
    final i = _catalog.indexWhere((e) => e.id == id);
    if (i < 0) continue;
    final c = _catalog[i];
    // এডমিন ফিচারের নাম/সাব-টাইটেল বদলালে সেটাই দেখায়
    final f = hub.activeFeatures.where((x) => x.id == id);
    if (f.isNotEmpty && f.first.title.isNotEmpty) {
      out.add(_Sc(c.id, f.first.title, f.first.subtitle.isNotEmpty ? f.first.subtitle : c.sub, c.icon, c.open));
    } else {
      out.add(c);
    }
  }
  for (final f in hub.activeFeatures) {
    if (f.kind != 'builtin' && f.onHome && !out.any((e) => e.id == f.id) && !_catalog.any((e) => e.id == f.id)) {
      out.add(_Sc(f.id, f.title, f.subtitle, iconFor(f.icon), (c, h) => openFeature(c, f)));
    }
  }
  return out;
}

/// নিজে-নিজে ধীরে ডান থেকে বামে ঘুরতে থাকা কার্ডের সারি (শুরু-শেষ বোঝা যায় না)।
/// আঙুল দিলে থামে, ছাড়লে আবার চলে।
class HomeShortcuts extends StatefulWidget {
  const HomeShortcuts({super.key});
  @override
  State<HomeShortcuts> createState() => _HomeShortcutsState();
}

class _HomeShortcutsState extends State<HomeShortcuts> with SingleTickerProviderStateMixin {
  ScrollController? _ctl;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  bool _touching = false;
  DateTime _resumeAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _n = 0;
  double _step = 0;

  static const _gap = 8.0;
  static const _speed = 16.0; // পিক্সেল/সেকেন্ড — ধীর

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration t) {
    final dt = (t - _last).inMicroseconds / 1e6;
    _last = t;
    final c = _ctl;
    if (c == null || !c.hasClients || _touching || _n < 2) return;
    if (DateTime.now().isBefore(_resumeAt)) return;
    c.jumpTo(c.offset + _speed * math.min(dt, 0.05));
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _ctl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final list = _shortcuts(hub);
    if (list.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - _gap * 3) / 4;
      _step = w + _gap;
      if (_ctl == null || _n != list.length) {
        // n-এর গুণিতক অফসেট থেকে শুরু, যাতে পেছনেও অসীম মনে হয়
        final start = list.length * _step * 5000;
        _ctl?.dispose();
        _ctl = ScrollController(initialScrollOffset: start);
        _n = list.length;
      }
      return SizedBox(
        height: 112,
        child: Listener(
          onPointerDown: (_) => _touching = true,
          onPointerUp: (_) {
            _touching = false;
            _resumeAt = DateTime.now().add(const Duration(seconds: 2));
          },
          onPointerCancel: (_) {
            _touching = false;
            _resumeAt = DateTime.now().add(const Duration(seconds: 2));
          },
          child: ListView.builder(
            controller: _ctl,
            scrollDirection: Axis.horizontal,
            itemExtent: _step,
            itemBuilder: (context, i) {
              final it = list[i % list.length];
              return Padding(
                padding: const EdgeInsets.only(right: _gap),
                child: _ShortcutTile(it: it, onTap: () => it.open(context, hub)),
              );
            },
          ),
        ),
      );
    });
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({required this.it, required this.onTap});
  final _Sc it;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        decoration: BoxDecoration(
          gradient: dark
              ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x38FFFFFF), Color(0x12FFFFFF)])
              : null,
          color: dark ? null : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Brand.gold.withAlpha(dark ? 100 : 110), width: 1),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? 0.35 : 0.08), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withAlpha(dark ? 95 : 18),
                border: Border.all(color: Brand.gold.withAlpha(190), width: 1.3),
                boxShadow: [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 12)],
              ),
              child: Icon(it.icon, size: 24, color: dark ? Brand.gold : Brand.emerald),
            ),
            const SizedBox(height: 7),
            Text(it.title, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, height: 1.2)),
            if (it.sub.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(it.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: context.softText)),
              ),
          ],
        ),
      ),
    );
  }
}
