import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'features_screen.dart';
import 'library_screen.dart';
import 'topics_screen.dart';
import 'prayer_tracker_screen.dart';
import 'khatm_screen.dart';
import 'words_screen.dart';
import 'hifz_screen.dart';
import 'mirath_screen.dart';
import 'package:url_launcher/url_launcher.dart';

/// আরও — সব ফিচার এক জায়গায়, আলাদা আলাদা সেকশনে (খোঁজা ও বিভাগ বাছাইসহ)।
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  String _q = '';
  String _cat = 'সব';

  Widget _mine(BuildContext context, IconData i, String t, String s, Widget page) => SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        child: Row(children: [
          IconBadge(i, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.softText)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final all = hub.activeFeatures;
    final cats = <String>['সব', ...{for (final f in all) f.category}];
    final shown = all.where((f) {
      final okCat = _cat == 'সব' || f.category == _cat;
      final okQ = _q.isEmpty || f.title.contains(_q) || f.subtitle.contains(_q);
      return okCat && okQ;
    }).toList();
    final groups = <String, List<FeatureDef>>{};
    for (final f in shown) {
      groups.putIfAbsent(f.category, () => []).add(f);
    }
    final showMine = _q.isEmpty && _cat == 'সব';

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('আরও'),
          Text('${bn(all.length)}টি ফিচার • ${bn(cats.length - 1)}টি বিভাগ',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
              for (final c in cats)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                ),
            ]),
          ),
          if (showMine) ...[
            const SectionTitle('আমার সংগ্রহ'),
            Row(children: [
              Expanded(child: _mine(context, Icons.bookmarks_rounded, 'সংরক্ষিত আয়াত', 'বুকমার্ক', const BookmarksScreen())),
              const SizedBox(width: 10),
              Expanded(child: _mine(context, Icons.local_library_rounded, 'ইসলামিক বই', 'বইয়ের সংগ্রহ', const LibraryScreen())),
            ]),
            const SectionTitle('কুরআন ও আমল'),
            Row(children: [
              Expanded(child: _mine(context, Icons.category_rounded, 'বিষয়ভিত্তিক আয়াত', 'বিষয় ধরে পড়ুন', const TopicsScreen())),
              const SizedBox(width: 10),
              Expanded(child: _mine(context, Icons.event_available_rounded, 'খতম পরিকল্পনা', 'দিনের ভাগ', const KhatmScreen())),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _mine(context, Icons.balance_rounded, 'মীরাস ক্যালকুলেটর', 'উত্তরাধিকার হিসাব', const MirathScreen())),
              const SizedBox(width: 10),
              Expanded(child: _mine(context, Icons.translate_rounded, 'কুরআনের শব্দ শিখি', '৩০০ শব্দ', const WordsScreen())),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _mine(context, Icons.auto_stories_rounded, 'হিফজ মোড', 'মুখস্থ ও রিভিশন', const HifzScreen())),
              const Expanded(child: SizedBox()),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _mine(context, Icons.checklist_rounded, 'নামাজ ট্র্যাকার', 'ওয়াক্তের হিসাব', const PrayerTrackerScreen())),
              const SizedBox(width: 10),
              Expanded(
                child: SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  onTap: () async {
                    final ok = await launchUrl(Uri.parse('geo:0,0?q=mosque'), mode: LaunchMode.externalApplication).catchError((_) => false);
                    if (!ok) await launchUrl(Uri.parse('https://www.google.com/maps/search/mosque'), mode: LaunchMode.externalApplication);
                  },
                  child: Row(children: [
                    const IconBadge(Icons.place_rounded, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('মসজিদ আশেপাশে', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800)),
                        Text('ম্যাপে খুঁজুন', style: TextStyle(fontSize: 11.5, color: context.softText)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ]),
          ],
          if (shown.isEmpty) const SizedBox(height: 300, child: EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি')),
          for (final e in groups.entries) ...[
            SectionTitle(e.key, trailing: Text('${bn(e.value.length)}টি', style: TextStyle(color: context.softText))),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.78,
              children: [for (final f in e.value) FeatureTile(f: f)],
            ),
          ],
          const SizedBox(height: 20),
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
