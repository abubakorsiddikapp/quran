import 'package:flutter/material.dart';
import '../data/juz_names.dart';
import '../services/remote.dart';
import '../services/ads.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/prefs.dart';
import '../services/quran_service.dart';
import '../widgets/common.dart';
import 'download_screen.dart';
import 'reader_screen.dart';
import 'surah_alarm_screen.dart';

class QuranListScreen extends StatefulWidget {
  const QuranListScreen({super.key});
  @override
  State<QuranListScreen> createState() => _QuranListScreenState();
}

class _QuranListScreenState extends State<QuranListScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  String _q = '';
  String _type = 'all'; // all | M | D
  bool _searching = false;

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
        toolbarHeight: 52,
        titleSpacing: 16,
        title: _searching
            ? TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'সূরার নাম বা নম্বর...',
                  border: InputBorder.none,
                  isDense: true,
                ),
              )
            : const Text('আল-কুরআন', style: TextStyle(fontSize: 19)),
        actions: [
          IconButton(
            tooltip: _searching ? 'বন্ধ' : 'খুঁজুন',
            iconSize: 22,
            visualDensity: VisualDensity.compact,
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _q = '';
            }),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'একসাথে ডাউনলোড',
            iconSize: 22,
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DownloadScreen())),
            icon: const Icon(Icons.download_for_offline_rounded),
          ),
          IconButton(
            tooltip: 'সুরা অ্যালার্ম',
            iconSize: 22,
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SurahAlarmScreen())),
            icon: const Icon(Icons.alarm_add_rounded, color: Brand.gold),
          ),
          PopupMenuButton<String>(
            tooltip: 'ফিল্টার',
            icon: Icon(Icons.filter_list_rounded, color: _type == 'all' ? null : Brand.gold),
            onSelected: (v) => setState(() => _type = v),
            itemBuilder: (_) => [
              CheckedPopupMenuItem(value: 'all', checked: _type == 'all', child: const Text('সকল সূরা')),
              CheckedPopupMenuItem(value: 'M', checked: _type == 'M', child: const Text('মাক্কী')),
              CheckedPopupMenuItem(value: 'D', checked: _type == 'D', child: const Text('মাদানী')),
            ],
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: SizedBox(
            height: 40,
            child: TabBar(
              controller: _tab,
              dividerColor: Colors.transparent,
              labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              tabs: const [Tab(height: 38, text: 'সূরা'), Tab(height: 38, text: 'পারা'), Tab(height: 38, text: 'বুকমার্ক')],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _surahList(context, s, q),
          _juzList(context, q),
          _bookmarks(context, s, q),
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
    final every = AdsService.inlineEvery(context.watch<RemoteHub>(), 'quran_inline');
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
            itemCount: AdsService.inlineCount(list.length, every),
            itemBuilder: (_, i) {
              if (AdsService.isInlineAd(i, every)) return const AdSlot(slot: 'quran_inline');
              final m = list[AdsService.inlineItem(i, every)];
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
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
      itemCount: q.juzs.length,
      itemBuilder: (_, i) {
        final j = q.juzs[i];
        final m = q.surah(j.surah);
        final nm = juzName(j.juz);
        final next = i + 1 < q.juzs.length ? q.juzs[i + 1] : null;
        String range = '';
        if (next != null) {
          var es = next.surah;
          var ea = next.ayah - 1;
          if (ea < 1) {
            es = next.surah - 1;
            ea = q.surah(es).ayahs;
          }
          range = es == j.surah ? 'আয়াত ${bn(j.ayah)}–${bn(ea)}' : 'সূরা ${q.surah(es).bn} ${bn(ea)} পর্যন্ত';
        } else {
          range = 'শেষ পর্যন্ত';
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            onTap: () => open(context, j.surah, ayah: j.ayah),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: Brand.heroGradient,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Brand.gold, width: 1.4),
                  ),
                  child: Text(bn(j.juz), style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('পারা ${bn(j.juz)} • ${nm.bn}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      const SizedBox(height: 2),
                      Text('সূরা ${m.bn}, আয়াত ${bn(j.ayah)} থেকে', style: TextStyle(color: context.softText, fontSize: 12.5)),
                      Text(range, style: TextStyle(color: context.accent, fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(nm.ar, textDirection: TextDirection.rtl, style: arabicStyle(20, color: context.accent).copyWith(height: 1.4)),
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
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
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
