import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

class QuranListScreen extends StatefulWidget {
  const QuranListScreen({super.key});
  @override
  State<QuranListScreen> createState() => _QuranListScreenState();
}

class _QuranListScreenState extends State<QuranListScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  String _q = '';
  String _type = 'all'; // all | M | D

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final q = QuranService.instance;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('আল-কুরআন'),
            Text('সূরা সূচি', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: InputDecoration(
                hintText: 'সূরার নাম বা নম্বর খুঁজুন...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: context.cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              ),
            ),
          ),
          TabBar(
            controller: _tab,
            dividerColor: Colors.transparent,
            tabs: const [Tab(text: 'সূরা'), Tab(text: 'পারা'), Tab(text: 'বুকমার্ক')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _surahList(context, s, q),
                _juzList(context, q),
                _bookmarks(context, s, q),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _surahList(BuildContext context, AppSettings s, QuranService q) {
    final list = q.surahs.where((m) {
      if (_type == 'M' && !m.meccan) return false;
      if (_type == 'D' && m.meccan) return false;
      if (_q.isEmpty) return true;
      return m.bn.contains(_q) || m.ar.contains(_q) || m.meaning.contains(_q) || m.n.toString() == _q || bn(m.n) == _q;
    }).toList();
    final mCount = q.surahs.where((m) => m.meccan).length;
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _chip('সকল সূরা', 'all'),
              _chip('মাক্কী (${bn(mCount)})', 'M'),
              _chip('মাদানী (${bn(q.surahs.length - mCount)})', 'D'),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final m = list[i];
              final isLast = s.lastSurah == m.n;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  accentLeft: isLast,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () => open(context, m.n),
                  child: Row(
                    children: [
                      AyahBadge(bn(m.n)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(m.bn, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                                  decoration: BoxDecoration(color: Brand.gold.withAlpha(40), borderRadius: BorderRadius.circular(8)),
                                  child: Text(m.meccan ? 'মাক্কী' : 'মাদানী', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Brand.goldDeep)),
                                ),
                              ],
                            ),
                            Text('${m.meaning} • ${bn(m.ayahs)} আয়াত', style: TextStyle(color: context.softText, fontSize: 12.5)),
                            if (isLast)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('সর্বশেষ পঠিত: আয়াত ${bn(s.lastAyah)}', style: TextStyle(color: context.accent, fontSize: 12, fontWeight: FontWeight.w700)),
                              ),
                          ],
                        ),
                      ),
                      Text(m.ar, style: arabicStyle(24, color: context.accent).copyWith(height: 1.3)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String v) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(label), selected: _type == v, onSelected: (_) => setState(() => _type = v)),
      );

  Widget _juzList(BuildContext context, QuranService q) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: q.juzs.length,
      itemBuilder: (_, i) {
        final j = q.juzs[i];
        final m = q.surah(j.surah);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            onTap: () => open(context, j.surah, ayah: j.ayah),
            child: Row(
              children: [
                AyahBadge(bn(j.juz)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('পারা ${bn(j.juz)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('শুরু: সূরা ${m.bn}, আয়াত ${bn(j.ayah)}', style: TextStyle(color: context.softText, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bookmarks(BuildContext context, AppSettings s, QuranService q) {
    final keys = s.bookmarks.toList()
      ..sort((a, b) {
        final pa = a.split(':').map(int.parse).toList();
        final pb = b.split(':').map(int.parse).toList();
        return pa[0] != pb[0] ? pa[0].compareTo(pb[0]) : pa[1].compareTo(pb[1]);
      });
    if (keys.isEmpty) {
      return const EmptyState(Icons.bookmark_border_rounded, 'কোনো বুকমার্ক নেই।\nআয়াতের বুকমার্ক আইকনে চাপ দিয়ে সংরক্ষণ করুন।');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: keys.length,
      itemBuilder: (_, i) {
        final p = keys[i].split(':').map(int.parse).toList();
        final m = q.surah(p[0]);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            onTap: () => open(context, p[0], ayah: p[1]),
            child: Row(
              children: [
                const IconBadge(Icons.bookmark_rounded, gold: true),
                const SizedBox(width: 12),
                Expanded(child: Text('সূরা ${m.bn} • আয়াত ${bn(p[1])}', style: const TextStyle(fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => s.toggleBookmark(p[0], p[1]), icon: const Icon(Icons.delete_outline_rounded)),
              ],
            ),
          ),
        );
      },
    );
  }

  void open(BuildContext context, int surah, {int? ayah}) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderScreen(surah: surah, ayah: ayah)));
  }
}
