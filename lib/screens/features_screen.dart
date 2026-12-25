import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/boot.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'calendar_screen.dart';
import 'content_screens.dart';
import 'dua_screens.dart';
import 'notices_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'reader_screen.dart';
import 'tasbih_screen.dart';
import 'zakat_screen.dart';

/// ফিচার খোলার কেন্দ্রীয় ফাংশন — বিল্ট-ইন, লেখা-পাতা, তালিকা বা লিংক।
void openFeature(BuildContext context, FeatureDef f) {
  Boot.track('f_${f.id}');
  if (f.id == 'names99' || f.id == 'duas') {
    Navigator.push(context, MaterialPageRoute(builder: (_) => f.id == 'duas' ? const DuaScreen() : const AsmaulHusnaScreen()));
    return;
  }
  Widget? page;
  switch (f.kind) {
    case 'link':
      if (f.body.isNotEmpty) launchUrl(Uri.parse(f.body), mode: LaunchMode.externalApplication);
      return;
    case 'page':
      page = ContentPageScreen(feature: f);
      break;
    case 'list':
      page = ContentListScreen(feature: f);
      break;
    default:
      switch (f.id) {
        case 'quran':
          appTab.value = 1;
          return;
        case 'prayer_times':
          page = const PrayerScreen();
          break;
        case 'ayatul_kursi':
          page = const ReaderScreen(surah: 2, ayah: 255);
          break;
        case 'qibla':
          page = const QiblaScreen();
          break;
        case 'tasbih':
          page = const TasbihScreen();
          break;
        case 'calendar':
          page = const CalendarScreen();
          break;
        case 'zakat':
          page = const ZakatScreen();
          break;
        case 'notices':
          page = const NoticesScreen();
          break;
        default:
          return;
      }
  }
  Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
}

class FeatureTile extends StatelessWidget {
  const FeatureTile({super.key, required this.f});
  final FeatureDef f;
  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        onTap: () => openFeature(context, f),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconBadge(iconFor(f.icon), size: 42),
            const SizedBox(height: 8),
            Text(f.title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.25)),
            if (f.subtitle.isNotEmpty)
              Text(f.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9.5, color: context.softText)),
          ],
        ),
      );
}

class FeaturesScreen extends StatefulWidget {
  const FeaturesScreen({super.key});
  @override
  State<FeaturesScreen> createState() => _FeaturesScreenState();
}

class _FeaturesScreenState extends State<FeaturesScreen> {
  String _q = '';
  String _cat = 'সব';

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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('সব ফিচার'),
            Text('${bn(all.length)}টি ফিচার • ${bn(cats.length - 1)}টি বিভাগ',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
          ],
        ),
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
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                  ),
              ],
            ),
          ),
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
        ],
      ),
    );
  }
}
