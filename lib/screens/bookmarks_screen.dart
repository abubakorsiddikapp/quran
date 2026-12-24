import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../widgets/ayah_image.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

/// সংরক্ষিত আয়াত: সূরা অনুযায়ী সাজানো, আয়াতের পূর্বরূপসহ। বাঁ/ডানে টেনে মোছা যায় (আনডুসহ)।
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final q = QuranService.instance;
    final keys = s.bookmarks.toList()
      ..sort((a, b) {
        final pa = a.split(':').map(int.parse).toList();
        final pb = b.split(':').map(int.parse).toList();
        return pa[0] != pb[0] ? pa[0].compareTo(pb[0]) : pa[1].compareTo(pb[1]);
      });
    return Scaffold(
      appBar: AppBar(title: const Text('সংরক্ষিত আয়াত')),
      body: keys.isEmpty
          ? const EmptyState(Icons.bookmark_border_rounded, 'কোনো বুকমার্ক নেই।\nআয়াতের বুকমার্ক আইকনে চাপ দিয়ে সংরক্ষণ করুন।')
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 28),
              itemCount: keys.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  final surahs = keys.map((k) => k.split(':').first).toSet().length;
                  return Container(
                    margin: const EdgeInsets.fromLTRB(10, 4, 10, 14),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: Brand.heroGradient,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Brand.gold.withOpacity(0.35)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.bookmarks_rounded, color: Brand.gold, size: 34),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${bn(keys.length)}টি আয়াত সংরক্ষিত', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          Text('${bn(surahs)}টি সূরা থেকে • টেনে সরিয়ে মুছুন', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                        ]),
                      ),
                    ]),
                  );
                }
                final k = keys[i - 1];
                final p = k.split(':').map(int.parse).toList();
                final m = q.surah(p[0]);
                return Dismissible(
                  key: ValueKey(k),
                  background: Container(
                    margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                    decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.8), borderRadius: BorderRadius.circular(24)),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 24),
                    child: const Icon(Icons.delete_rounded, color: Colors.white),
                  ),
                  secondaryBackground: Container(
                    margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                    decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.8), borderRadius: BorderRadius.circular(24)),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child: const Icon(Icons.delete_rounded, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    s.toggleBookmark(p[0], p[1]);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: const Text('বুকমার্ক মোছা হয়েছে'),
                      action: SnackBarAction(label: 'ফিরিয়ে আনুন', onPressed: () => s.toggleBookmark(p[0], p[1])),
                    ));
                  },
                  child: _BookmarkCard(surah: p[0], ayah: p[1], surahName: m.bn),
                );
              },
            ),
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({required this.surah, required this.ayah, required this.surahName});
  final int surah, ayah;
  final String surahName;

  Future<Ayah?> _load() async {
    try {
      final l = await QuranService.instance.loadText(surah);
      return l.firstWhere((a) => a.n == ayah);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.gold.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(context.isDark ? 0.25 : 0.06), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: surah, ayah: ayah))),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(width: 5, color: Brand.gold),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                child: FutureBuilder<Ayah?>(
                  future: _load(),
                  builder: (context, snap) {
                    final a = snap.data;
                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        AyahBadge(bn(ayah), size: 36),
                        const SizedBox(width: 10),
                        Expanded(child: Text('সূরা $surahName • ${bn(surah)}:${bn(ayah)}', style: TextStyle(fontWeight: FontWeight.w800, color: context.accent))),
                        if (a != null)
                          IconButton(
                            tooltip: 'ছবি শেয়ার',
                            icon: const Icon(Icons.image_rounded, size: 21),
                            onPressed: () => showAyahImageSheet(context, surahName: surahName, surah: surah, ayah: ayah, arabic: a.ar, translation: a.bn),
                          ),
                      ]),
                      if (a != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(a.ar, maxLines: 3, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: arabicStyle(22).copyWith(height: 1.9)),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(a.bn, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.softText, height: 1.6, fontSize: 14)),
                        ),
                      ] else if (snap.connectionState == ConnectionState.waiting)
                        const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(minHeight: 2)),
                    ]);
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
