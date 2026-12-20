import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../services/quran_service.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// হাদিস গ্রন্থ — hadith-api (fawazahmed0) এর আরবি ও বাংলা এডিশন থেকে, অধ্যায় ধরে লোড হয়ে ফোনে ক্যাশ থাকে।
/// টেক্সট অ্যাপে হাতে লেখা নেই; মান (গ্রেড) ডেটাতে থাকলে তবেই দেখানো হয়।
class HBook {
  HBook(this.id, this.name, this.ben, this.ara, this.sections, this.arName);
  final String id, name, ben, ara, arName;
  final int sections;
}

Future<Map<String, String>> _loadNames(String ben) async {
  try {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('hdn_$ben');
    if (s == null) return {};
    return (jsonDecode(s) as Map).map((k, v) => MapEntry('$k', '$v'));
  } catch (_) {
    return {};
  }
}

Future<void> _saveName(String ben, int n, String name) async {
  try {
    final m = await _loadNames(ben);
    m['$n'] = name;
    final p = await SharedPreferences.getInstance();
    await p.setString('hdn_$ben', jsonEncode(m));
  } catch (_) {}
}

List<HBook> _books(RemoteHub hub) => ((hub.config['hadithBooks'] as List?) ?? [])
    .whereType<Map>()
    .where((m) => '${m['ben'] ?? ''}'.isNotEmpty)
    .map((m) => HBook('${m['id'] ?? m['ben']}', '${m['name'] ?? m['ben']}', '${m['ben']}', '${m['ara'] ?? ''}', int.tryParse('${m['sections'] ?? ''}') ?? 0, '${m['arName'] ?? ''}'))
    .toList();

String _base(RemoteHub hub) =>
    (hub.sub('hadithApi')['baseUrl'] ?? 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1') as String;

String _url(String base, String ed, int n) => '$base/editions/$ed/sections/$n.min.json';

/// ওপরের নেভিগেশন: বই › অধ্যায়, সাথে ফেরার বোতাম
class _Crumb extends StatelessWidget {
  const _Crumb({required this.book, this.chapter});
  final HBook book;
  final String? chapter;
  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    Widget btn(String label, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ActionChip(
            avatar: const Icon(Icons.arrow_back_rounded, size: 16),
            label: Text(label, style: const TextStyle(fontSize: 12.5)),
            onPressed: f,
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            if (chapter != null) btn('অধ্যায় তালিকায় ফিরুন', () => nav.pop()),
            btn('বই তালিকায় ফিরুন', () => nav.popUntil((r) => r.settings.name == 'hbooks' || r.isFirst)),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Icon(Icons.auto_stories_rounded, size: 16, color: context.accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              chapter == null ? book.name : '${book.name}  ›  $chapter',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: context.accent),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// হাদিসের টেক্সট সাজানো: রাবী (সোনালি ব্যাকগ্রাউন্ড), সূত্র/তথ্যসূত্র (সবুজ), "আল্লাহর রাসূল" (গোলাপি)।
/// শুধু রঙ বসে; টেক্সট বদলায় না।
InlineSpan richHadith(BuildContext context, String text) {
  const base = TextStyle(fontSize: 15.5, height: 1.9);
  final green = context.isDark ? const Color(0xFF3DDC97) : const Color(0xFF0B7A55);
  final pink = context.isDark ? const Color(0xFFFF9AA2) : const Color(0xFFC2185B);
  final re = RegExp(
      r'^[^।\n]{1,80}?(?= হতে (?:বর্ণিত|বর্ণনা))'
      r'|\([^()]*(?:আধুনিক প্রকাশনী|ইসলামিক ফাউন্ডেশন|মুসলিম|আহমাদ|হাঃ|বুখারী)[^()]*\)'
      r'|\([০-৯0-9][০-৯0-9, ।\-]{2,}\)'
      r'|আল্লাহ্?র রাসূল');
  final spans = <TextSpan>[];
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    final s = m.group(0)!;
    TextStyle st;
    if (m.start == 0 && !s.startsWith('(') && !s.startsWith('আল্লাহ')) {
      st = TextStyle(fontWeight: FontWeight.w800, backgroundColor: context.accent.withOpacity(0.16));
    } else if (s.startsWith('(')) {
      st = TextStyle(color: green, fontWeight: FontWeight.w700, fontSize: 14);
    } else {
      st = TextStyle(color: pink, fontWeight: FontWeight.w700);
    }
    spans.add(TextSpan(text: s, style: st));
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return TextSpan(style: base, children: spans);
}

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
          onTap: () => Navigator.push(context, MaterialPageRoute(settings: const RouteSettings(name: 'hbooks'), builder: (_) => const BooksScreen())),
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
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              for (final b in books)
                SoftCard(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SectionsScreen(book: b))),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (b.arName.isNotEmpty)
                          Align(alignment: Alignment.centerRight, child: Text(b.arName, textDirection: TextDirection.rtl, style: arabicStyle(18, color: context.accent))),
                        const Spacer(),
                        Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        if (b.sections > 0) Text('${b.sections}টি অধ্যায়', style: TextStyle(fontSize: 12, color: context.softText)),
                      ],
                    ),
                  ),
                ),
            ],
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
  Map<String, String> _names = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final n = await _loadNames(widget.book.ben);
    if (mounted) setState(() => _names = n);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.book.sections > 0 ? widget.book.sections : 1;
    return Scaffold(
      appBar: AppBar(title: Text(widget.book.name)),
      body: Column(children: [
        _Crumb(book: widget.book),
        Expanded(child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: count,
        itemBuilder: (_, i) {
          final n = i + 1;
          final name = _names['$n'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SoftCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AyahBadge('$n'),
                title: Text(name ?? 'অধ্যায় $n', style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  await Navigator.push(
                      context, MaterialPageRoute(builder: (_) => HadithListScreen(book: widget.book, section: n, title: name ?? 'অধ্যায় $n')));
                  _refresh();
                },
              ),
            ),
          );
        },
      )),
      ]),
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
  dynamic _meta;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _saveSectionName(List<Map<String, dynamic>> _) {
    final d = _meta;
    if (d is Map) {
      final md = d['metadata'];
      if (md is Map) {
        final sec = md['section'];
        if (sec is Map && sec['${widget.section}'] != null) {
          _saveName(widget.book.ben, widget.section, '${sec['${widget.section}']}');
        }
      }
    }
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
      final raw = await q.fetchJsonCached('hd_${widget.book.ben}_${widget.section}.json', _url(base, widget.book.ben, widget.section));
      _meta = raw;
      final ben = _list(raw);
      var ara = <String, String>{};
      if (widget.book.ara.isNotEmpty) {
        try {
          final a = _list(await q.fetchJsonCached('hd_${widget.book.ara}_${widget.section}.json', _url(base, widget.book.ara, widget.section)));
          ara = {for (final h in a) '${h['hadithnumber']}': '${h['text'] ?? ''}'};
        } catch (_) {}
      }
      _saveSectionName(ben);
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
              : Builder(builder: (context) {
                  final shown = _q.isEmpty
                      ? _items!
                      : _items!.where((h) => '${h['text']} ${h['_ar']} ${h['hadithnumber']}'.contains(_q)).toList();
                  return Column(children: [
                    _Crumb(book: widget.book, chapter: widget.title),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: TextField(
                        onChanged: (v) => setState(() => _q = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'এই অধ্যায়ে সার্চ করুন...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: context.cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    Expanded(
                      child: shown.isEmpty
                          ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি।')
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: shown.length,
                              itemBuilder: (_, i) => _Card(book: widget.book, h: shown[i]),
                            ),
                    ),
                  ]);
                }),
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
          Text.rich(richHadith(context, text)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: context.accent.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
              child: Text('#$num', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.accent)),
            ),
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
