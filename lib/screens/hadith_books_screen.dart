import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// হাদিস গ্রন্থ — hadith-api (fawazahmed0) এর আরবি ও বাংলা এডিশন থেকে, অধ্যায় ধরে লোড হয়ে ফোনে ক্যাশ থাকে।
/// টেক্সট অ্যাপে হাতে লেখা নেই; মান (গ্রেড) ডেটাতে থাকলে তবেই দেখানো হয়।
class HBook {
  HBook(this.id, this.name, this.ben, this.ara);
  final String id, name, ben, ara;
}

List<HBook> _books(RemoteHub hub) => ((hub.config['hadithBooks'] as List?) ?? [])
    .whereType<Map>()
    .where((m) => '${m['ben'] ?? ''}'.isNotEmpty)
    .map((m) => HBook('${m['id'] ?? m['ben']}', '${m['name'] ?? m['ben']}', '${m['ben']}', '${m['ara'] ?? ''}'))
    .toList();

String _base(RemoteHub hub) =>
    (hub.sub('hadithApi')['baseUrl'] ?? 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1') as String;

String _url(String base, String ed, int n) => '$base/editions/$ed/sections/$n.min.json';

class BooksEntryCard extends StatelessWidget {
  const BooksEntryCard({super.key});
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final books = _books(hub);
    if (books.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: SoftCard(
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BooksScreen())),
          child: Row(children: [
            const IconBadge(Icons.menu_book_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('হাদিস গ্রন্থ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(books.map((b) => b.name).join(' • '), style: TextStyle(fontSize: 12.5, color: context.softText)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
      ),
    );
  }
}

class BooksScreen extends StatelessWidget {
  const BooksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final books = _books(context.watch<RemoteHub>());
    return Scaffold(
      appBar: AppBar(title: const Text('হাদিস গ্রন্থ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          for (final b in books)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const IconBadge(Icons.auto_stories_rounded),
                  title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SectionsScreen(book: b))),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('ডেটা: hadith-api (ওপেন সোর্স)। অধ্যায় প্রথমবার খুললে ইন্টারনেট লাগে, পরে অফলাইনেও চলে।',
                style: TextStyle(fontSize: 12, color: context.softText)),
          ),
        ],
      ),
    );
  }
}

class SectionsScreen extends StatefulWidget {
  const SectionsScreen({super.key, required this.book});
  final HBook book;
  @override
  State<SectionsScreen> createState() => _SectionsScreenState();
}

class _SectionsScreenState extends State<SectionsScreen> {
  List<MapEntry<int, String>>? _secs;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final hub = context.read<RemoteHub>();
      final d = await QuranService.instance.fetchJsonCached('hd_${widget.book.ben}_1.json', _url(_base(hub), widget.book.ben, 1));
      dynamic sec;
      if (d is Map) {
        final md = d['metadata'];
        if (md is Map) sec = md['section'];
      }
      final list = <MapEntry<int, String>>[];
      if (sec is Map) {
        sec.forEach((k, v) {
          final n = int.tryParse('$k');
          if (n != null && '$v'.trim().isNotEmpty) list.add(MapEntry(n, '$v'.trim()));
        });
        list.sort((a, b) => a.key.compareTo(b.key));
      }
      if (list.isEmpty) throw Exception('অধ্যায়ের তালিকা পাওয়া যায়নি');
      if (mounted) setState(() => _secs = list);
    } catch (e) {
      if (mounted) setState(() => _err = 'লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।\n(${'$e'.replaceAll('Exception: ', '')})');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.book.name)),
      body: _err != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_err!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা')),
                ]),
              ),
            )
          : _secs == null
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: _secs!.length,
                  itemBuilder: (_, i) {
                    final s = _secs![i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SoftCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: AyahBadge('${s.key}'),
                          title: Text(s.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => HadithListScreen(book: widget.book, section: s.key, title: s.value))),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class HadithListScreen extends StatefulWidget {
  const HadithListScreen({super.key, required this.book, required this.section, required this.title});
  final HBook book;
  final int section;
  final String title;
  @override
  State<HadithListScreen> createState() => _HadithListScreenState();
}

class _HadithListScreenState extends State<HadithListScreen> {
  List<Map<String, dynamic>>? _items;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(dynamic d) {
    dynamic raw;
    if (d is Map) raw = d['hadiths'];
    final l = raw is List ? raw : const [];
    return l.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final hub = context.read<RemoteHub>();
      final base = _base(hub);
      final q = QuranService.instance;
      final ben = _list(await q.fetchJsonCached('hd_${widget.book.ben}_${widget.section}.json', _url(base, widget.book.ben, widget.section)));
      var ara = <String, String>{};
      if (widget.book.ara.isNotEmpty) {
        try {
          final a = _list(await q.fetchJsonCached('hd_${widget.book.ara}_${widget.section}.json', _url(base, widget.book.ara, widget.section)));
          ara = {for (final h in a) '${h['hadithnumber']}': '${h['text'] ?? ''}'};
        } catch (_) {}
      }
      for (final h in ben) {
        h['_ar'] = ara['${h['hadithnumber']}'] ?? '';
      }
      if (ben.isEmpty) throw Exception('এই অধ্যায়ে হাদিস পাওয়া যায়নি');
      if (mounted) setState(() => _items = ben);
    } catch (e) {
      if (mounted) setState(() => _err = 'লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।\n(${'$e'.replaceAll('Exception: ', '')})');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: _err != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_err!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _load, child: const Text('আবার চেষ্টা')),
                ]),
              ),
            )
          : _items == null
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: _items!.length,
                  itemBuilder: (_, i) => _Card(book: widget.book, h: _items![i]),
                ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.book, required this.h});
  final HBook book;
  final Map<String, dynamic> h;
  @override
  Widget build(BuildContext context) {
    final ar = '${h['_ar'] ?? ''}';
    final text = '${h['text'] ?? ''}'.trim();
    final num = '${h['hadithnumber'] ?? ''}';
    final grades = ((h['grades'] as List?) ?? const [])
        .whereType<Map>()
        .map((g) => '${g['name'] ?? ''}: ${g['grade'] ?? ''}'.trim())
        .where((s) => s.length > 2)
        .toList();
    final source = '${book.name}, হাদিস নং $num';
    final share = [if (ar.isNotEmpty) ar, text, 'সূত্র: $source', if (grades.isNotEmpty) 'মান: ${grades.join(', ')}', AppInfo.name].join('\n\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (ar.isNotEmpty) ...[
            Align(alignment: Alignment.centerRight, child: Text(ar, textDirection: TextDirection.rtl, style: arabicStyle(21))),
            const SizedBox(height: 10),
          ],
          Text(text, style: const TextStyle(fontSize: 15.5, height: 1.85)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(source, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: context.accent)),
            for (final g in grades)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Brand.goldSoft, borderRadius: BorderRadius.circular(8)),
                child: Text(g, style: const TextStyle(fontSize: 12, color: Brand.emeraldDeep, fontWeight: FontWeight.w700)),
              ),
          ]),
          Row(children: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: share));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('কপি'),
            ),
            TextButton.icon(onPressed: () => Share.share(share), icon: const Icon(Icons.share_rounded, size: 18), label: const Text('শেয়ার')),
          ]),
        ]),
      ),
    );
  }
}
