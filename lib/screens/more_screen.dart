import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'features_screen.dart';
import 'hifz_screen.dart';
import 'khatm_screen.dart';
import 'library_screen.dart';
import 'mirath_screen.dart';
import 'namaz_shikkha_screen.dart';
import 'prayer_tracker_screen.dart';
import 'topics_screen.dart';
import 'hajj_screen.dart';
import 'waaz_screen.dart';
import 'surah_alarm_screen.dart';
import 'words_screen.dart';
import 'ramadan_screen.dart';
import 'fitra_screen.dart';
import '../hub/hubs.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

/// "আরও" পেজের একটি ফিচার-কার্ড (সব ফিচার একই ডিজাইনে দেখানোর জন্য)
class _Item {
  const _Item(this.id, this.title, this.sub, this.icon, this.section, this.open);
  final String id, title, sub, section;
  final IconData icon;
  final void Function(BuildContext) open;
}

class _MoreScreenState extends State<MoreScreen> {
  String _q = '';
  String _cat = 'সব';

  @override
  void initState() {
    super.initState();
    moreCategory.addListener(_applyCat);
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyCat());
  }

  @override
  void dispose() {
    moreCategory.removeListener(_applyCat);
    super.dispose();
  }

  void _applyCat() {
    final v = moreCategory.value;
    if (v != null && mounted) {
      setState(() {
        _cat = v;
        _q = '';
      });
      moreCategory.value = null;
    }
  }

  /// বিভাগের ক্রম
  static const order = ['কুরআন', 'নামাজ ও পবিত্রতা', 'দোয়া, যিকির ও আমল', 'হাদিস ও ইসলামিক জ্ঞান', 'বিশেষ দিন', 'হিসাব-নিকাশ', 'অন্যান্য'];

  /// এডমিন প্যানেলের ফিচার কোন বিভাগে বসবে (আইডি ধরে)
  static const _place = {
    'quran': 'কুরআন',
    'ayatul_kursi': 'কুরআন',
    'qibla': 'নামাজ ও পবিত্রতা',
    'prayer_times': 'নামাজ ও পবিত্রতা',
    'tasbih': 'দোয়া, যিকির ও আমল',
    'duas': 'দোয়া, যিকির ও আমল',
    'names99': 'দোয়া, যিকির ও আমল',
    'calendar': 'বিশেষ দিন',
    'zakat': 'হিসাব-নিকাশ',
    'notices': 'অন্যান্য',
  };
  static const _alias = {'নামাজ': 'নামাজ ও পবিত্রতা', 'দোয়া ও আমল': 'দোয়া, যিকির ও আমল', 'হাদিস': 'হাদিস ও ইসলামিক জ্ঞান'};

  static void _go(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  List<_Item> _builtIn() => [
        _Item('topics', 'বিষয়ভিত্তিক আয়াত', 'বিষয় ধরে পড়ুন', Icons.category_rounded, 'কুরআন', (c) => _go(c, const TopicsScreen())),
        _Item('hifz', 'হিফজ মোড', 'মুখস্থ ও রিভিশন', Icons.auto_stories_rounded, 'কুরআন', (c) => _go(c, const HifzScreen())),
        _Item('khatm', 'খতম পরিকল্পনা', 'দিনের ভাগ', Icons.event_available_rounded, 'কুরআন', (c) => _go(c, const KhatmScreen())),
        _Item('words', 'কুরআনের অনুবাদ শিখি', 'বেশি আসা ৩০০ শব্দ', Icons.translate_rounded, 'কুরআন', (c) => _go(c, const WordsScreen())),
        _Item('surah_alarm', 'সুরা অ্যালার্ম', 'সময়মতো তিলাওয়াত বাজবে', Icons.alarm_add_rounded, 'কুরআন', (c) => _go(c, const SurahAlarmScreen())),
        _Item('bookmarks', 'সংরক্ষিত আয়াত', 'বুকমার্ক', Icons.bookmarks_rounded, 'কুরআন', (c) => _go(c, const BookmarksScreen())),
        _Item('namaz_shikkha', 'নামাজ শিক্ষা', 'নামাজ শেখার পাঠ', Icons.school_rounded, 'নামাজ ও পবিত্রতা', (c) => _go(c, const NamazShikkhaScreen())),
        _Item('tracker', 'নামাজ ট্র্যাকার', 'ওয়াক্তের হিসাব', Icons.checklist_rounded, 'নামাজ ও পবিত্রতা', (c) => _go(c, const PrayerTrackerScreen())),
        _Item('mosque', 'মসজিদ আশেপাশে', 'ম্যাপে খুঁজুন', Icons.place_rounded, 'নামাজ ও পবিত্রতা', (c) async {
          var ok = false;
          try {
            ok = await launchUrl(Uri.parse('geo:0,0?q=mosque'), mode: LaunchMode.externalApplication);
          } catch (_) {}
          if (!ok) await launchUrl(Uri.parse('https://www.google.com/maps/search/mosque'), mode: LaunchMode.externalApplication);
        }),
        _Item('hadith', 'হাদিস গ্রন্থ', 'বুখারী, মুসলিম ও আরও', Icons.menu_book_rounded, 'হাদিস ও ইসলামিক জ্ঞান', (c) => appTab.value = 2),
        _Item('waaz', 'ওয়াজ ও গজল', 'ভিডিও দেখুন-শুনুন', Icons.ondemand_video_rounded, 'হাদিস ও ইসলামিক জ্ঞান', (c) => _go(c, const WaazScreen())),
        _Item('library', 'ইসলামিক বই', 'বইয়ের সংগ্রহ', Icons.local_library_rounded, 'হাদিস ও ইসলামিক জ্ঞান', (c) => _go(c, const LibraryScreen())),
        _Item('qa', 'প্রশ্নোত্তর', 'জানুন ও জিজ্ঞাসা করুন', Icons.forum_rounded, 'হাদিস ও ইসলামিক জ্ঞান', (c) => appTab.value = 3),
        _Item('hajj', 'হজ্ব ট্র্যাকার', 'ধাপে ধাপে হজ্ব ও ওমরাহ', Icons.mosque_rounded, 'বিশেষ দিন', (c) => _go(c, const HajjScreen())),
        for (final e in kHubEntries) _Item(e.id, e.title, e.sub, e.icon, e.section, (c) => openHub(c, e.def)),
        _Item('ramadan_time', 'রমজানের সময়সূচী', 'সাহরি-ইফতার ও কাউন্টডাউন', Icons.nights_stay_rounded, 'বিশেষ দিন', (c) => _go(c, const RamadanScreen())),
        _Item('fitra_calc', 'ফিতরা ক্যালকুলেটর', 'জনপ্রতি ও মোট হিসাব', Icons.calculate_rounded, 'হিসাব-নিকাশ', (c) => _go(c, const FitraScreen())),
        _Item('quiz', 'ইসলামিক কুইজ', 'জ্ঞান যাচাই করুন', Icons.quiz_rounded, 'হাদিস ও ইসলামিক জ্ঞান', (c) => openQuiz(c)),
        _Item('mirath', 'মীরাস ক্যালকুলেটর', 'উত্তরাধিকার হিসাব', Icons.balance_rounded, 'হিসাব-নিকাশ', (c) => _go(c, const MirathScreen())),
      ];

  Widget _card(BuildContext context, _Item it) => SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: () => it.open(context),
        child: Row(children: [
          IconBadge(it.icon, size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.25)),
              if (it.sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(it.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: context.softText))),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final built = _builtIn();
    final bIds = {for (final b in built) b.id};
    // বিল্ট-ইন ফিচারও এডমিন প্যানেল থেকে চালু/বন্ধ করা যায় (প্যানেলে না থাকলে ডিফল্ট চালু)
    final items = <_Item>[
      for (final f in hub.activeFeatures)
        if (!bIds.contains(f.id)) _Item(f.id, f.title, f.subtitle, iconFor(f.icon), _place[f.id] ?? _alias[f.category] ?? f.category, (c) => openFeature(c, f)),
      for (final b in built)
        if (hub.featureById(b.id)?.enabled != false)
          _Item(b.id, b.title, b.sub, b.icon, b.section, b.open),
    ];
    final secs = <String>[...order.where((s) => items.any((i) => i.section == s)), ...{for (final i in items) i.section}.where((s) => !order.contains(s))];
    final shown = items.where((i) {
      final okCat = _cat == 'সব' || i.section == _cat;
      final okQ = _q.isEmpty || i.title.contains(_q) || i.sub.contains(_q);
      return okCat && okQ;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('আরও'),
          Text('${bn(items.length)}টি ফিচার • ${bn(secs.length)}টি বিভাগ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
        children: [
          TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            decoration: InputDecoration(
              hintText: 'ফিচার খুঁজুন... (যেমন: দোয়া, যাকাত)',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: context.cardColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final c in ['সব', ...secs])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                ),
            ]),
          ),
          if (shown.isEmpty) const SizedBox(height: 300, child: EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি')),
          for (final s in secs)
            if (shown.any((i) => i.section == s)) ...[
              SectionTitle(s, trailing: Text('${bn(shown.where((i) => i.section == s).length)}টি', style: TextStyle(color: context.softText))),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [for (final i in shown.where((i) => i.section == s)) _card(context, i)],
              ),
            ],
          const SizedBox(height: 22),
          Center(
            child: Column(children: [
              const Text(AppInfo.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text(AppInfo.credit, style: TextStyle(fontSize: 12.5, color: context.softText, letterSpacing: .5)),
            ]),
          ),
        ],
      ),
    );
  }
}
