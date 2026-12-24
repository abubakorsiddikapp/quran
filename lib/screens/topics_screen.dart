import 'package:flutter/material.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../core/topics.dart';
import '../models/models.dart';
import '../services/quran_service.dart';
import '../widgets/ayah_image.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

/// বিষয়ভিত্তিক আয়াত: বিষয় বেছে নিলে সেই বিষয়ের আয়াতগুলো (আরবি + বাংলা অনুবাদ) দেখায়।
class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('বিষয়ভিত্তিক আয়াত')),
      body: GridView.count(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.25,
        children: [
          for (final t in topics)
            SoftCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TopicScreen(topic: t))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                IconBadge(t.icon, size: 40),
                const Spacer(),
                Text(t.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.25)),
                Text('${bn(t.refs.length)}টি রেফারেন্স • ${t.sub}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: context.softText)),
              ]),
            ),
        ],
      ),
    );
  }
}

class TopicScreen extends StatelessWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  Future<List<(int, Ayah)>> _load() async {
    final q = QuranService.instance;
    final out = <(int, Ayah)>[];
    for (final r in topic.refs) {
      final (s, from, to) = parseRef(r);
      final list = await q.loadText(s);
      for (var n = from; n <= to; n++) {
        final i = list.indexWhere((a) => a.n == n);
        if (i >= 0) out.add((s, list[i]));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topic.title)),
      body: FutureBuilder<List<(int, Ayah)>>(
        future: _load(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।', textAlign: TextAlign.center)));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 28),
            itemCount: items.length + 1,
            itemBuilder: (_, i) {
              if (i == 0) {
                return Container(
                  margin: const EdgeInsets.fromLTRB(10, 4, 10, 14),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: Brand.heroGradient,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Brand.gold.withOpacity(0.35)),
                  ),
                  child: Row(children: [
                    Icon(topic.icon, color: Brand.gold, size: 34),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(topic.title, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                        Text('${bn(items.length)}টি আয়াত • ${topic.sub}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                      ]),
                    ),
                  ]),
                );
              }
              final (s, a) = items[i - 1];
              final m = QuranService.instance.surah(s);
              return Container(
                margin: const EdgeInsets.fromLTRB(10, 0, 10, 14),
                decoration: BoxDecoration(
                  color: context.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Brand.gold.withOpacity(0.3)),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(context.isDark ? 0.25 : 0.06), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                padding: const EdgeInsets.fromLTRB(10, 12, 8, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    AyahBadge(bn(a.n), size: 36),
                    const SizedBox(width: 10),
                    Expanded(child: Text('সূরা ${m.bn} • ${bn(s)}:${bn(a.n)}', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent))),
                    IconButton(
                      tooltip: 'ছবি শেয়ার',
                      icon: const Icon(Icons.image_rounded, size: 21),
                      onPressed: () => showAyahImageSheet(context, surahName: m.bn, surah: s, ayah: a.n, arabic: a.ar, translation: a.bn),
                    ),
                    IconButton(
                      tooltip: 'সূরায় খুলুন',
                      icon: const Icon(Icons.open_in_new_rounded, size: 20),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: s, ayah: a.n))),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SizedBox(width: double.infinity, child: Text(a.ar, textAlign: TextAlign.right, textDirection: TextDirection.rtl, style: arabicStyle(24).copyWith(height: 2.0))),
                  ),
                  const SizedBox(height: 8),
                  Padding(padding: const EdgeInsets.only(right: 8), child: Text(a.bn, style: TextStyle(height: 1.75, color: context.softText, fontSize: 15))),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
