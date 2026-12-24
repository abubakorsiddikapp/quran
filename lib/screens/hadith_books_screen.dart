import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/hadith_names.dart';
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

// অধ্যায়ের (ইংরেজি) নাম ফোনে জমা থাকে; অধ্যায় খুললে বা "সব নাম লোড" করলে ভরে।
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

Future<void> _saveNames(String ben, Map<String, String> add) async {
  try {
    final m = await _loadNames(ben);
    m.addAll(add);
    final p = await SharedPreferences.getInstance();
    await p.setString('hdn_$ben', jsonEncode(m));
  } catch (_) {}
}

List<HBook> _books(RemoteHub hub) {
  final saved = ((hub.config['hadithBooks'] as List?) ?? []).whereType<Map>().toList();
  final ids = saved.map((m) => '${m['id'] ?? m['ben']}').toSet();
  // অ্যাডমিন প্যানেলে আগে সেভ করা তালিকায় নতুন বই না থাকলেও অ্যাপের ডিফল্ট বইগুলো যোগ হবে
  // (কোনো বই লুকাতে চাইলে সেই বইয়ে "hidden": true দিন)
  final extra = ((defaultConfig['hadithBooks'] as List?) ?? []).whereType<Map>().where((m) => !ids.contains('${m['id']}'));
  return [...saved, ...extra]
      .where((m) => '${m['ben'] ?? ''}'.isNotEmpty && m['hidden'] != true)
      .map((m) => HBook('${m['id'] ?? m['ben']}', '${m['name'] ?? m['ben']}', '${m['ben']}', '${m['ara'] ?? ''}',
          int.tryParse('${m['sections'] ?? ''}') ?? 0, '${m['arName'] ?? ''}'))
      .toList();
}

String _base(RemoteHub hub) =>
    (hub.sub('hadithApi')['baseUrl'] ?? 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1') as String;

String _url(String base, String ed, int n) => '$base/editions/$ed/sections/$n.min.json';

String? _sectionName(dynamic d, int n) {
  if (d is Map) {
    final md = d['metadata'];
    if (md is Map) {
      final sec = md['section'];
      if (sec is Map && sec['$n'] != null) return '${sec['$n']}'.trim();
    }
  }
  return null;
}

/// হাদিসের টেক্সট সাজানো: রাবী (হালকা হাইলাইট) ও তথ্যসূত্র (সবুজ)। শুধু রঙ বসে; টেক্সট বদলায় না।
InlineSpan richHadith(BuildContext context, String text) {
  final base = TextStyle(fontSize: 16, height: 1.95, color: Theme.of(context).textTheme.bodyLarge?.color);
  final green = context.isDark ? const Color(0xFF3DDC97) : const Color(0xFF0B7A55);
  final re = RegExp(
      r'^[^।\n]{1,80}?(?= হতে (?:বর্ণিত|বর্ণনা))'
      r'|\([^()]*(?:আধুনিক প্রকাশনী|ইসলামিক ফাউন্ডেশন|মুসলিম|আহমাদ|হাঃ|বুখারী)[^()]*\)'
      r'|\([০-৯0-9][০-৯0-9, ।\-]{2,}\)');
  final spans = <TextSpan>[];
  var last = 0;
  for (final m in re.allMatches(text)) {
    if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
    final s = m.group(0)!;
    TextStyle st;
    if (m.start == 0 && !s.startsWith('(')) {
      st = TextStyle(fontWeight: FontWeight.w800, backgroundColor: context.accent.withOpacity(0.16));
    } else {
      st = TextStyle(color: green, fontWeight: FontWeight.w700, fontSize: 14);
    }
    spans.add(TextSpan(text: s, style: st));
    last = m.end;
  }
  if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
  return TextSpan(style: base, children: spans);
}

/// সার্চের জন্য: হরকত বাদ, ইংরেজি/বাংলা সংখ্যা এক করা, ছোট হাতের অক্ষর, বাড়তি ফাঁকা বাদ।
String _norm(String t) {
  const bnD = '০১২৩৪৫৬৭৮৯';
  final b = StringBuffer();
  for (final r in t.runes) {
    if ((r >= 0x064B && r <= 0x065F) || r == 0x0670 || r == 0x0640 || (r >= 0x06D6 && r <= 0x06ED)) continue;
    final c = String.fromCharCode(r);
    final i = bnD.indexOf(c);
    b.write(i >= 0 ? '$i' : c);
  }
  return b
      .toString()
      .replaceAll(RegExp('[\u0623\u0625\u0622]'), '\u0627')
      .replaceAll('\u0649', '\u064A')
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// ওপরের সুন্দর হিরো কার্ড
class _Hero extends StatelessWidget {
  const _Hero({required this.arabic, required this.title, this.subtitle});
  final String arabic, title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        gradient: Brand.heroGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Brand.gold.withOpacity(0.35)),
        boxShadow: [BoxShadow(color: Brand.emerald.withOpacity(0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(children: [
        if (arabic.isNotEmpty)
          Text(arabic, textDirection: TextDirection.rtl, style: arabicStyle(26, color: Brand.gold).copyWith(height: 1.5)),
        const SizedBox(height: 4),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, height: 1.4)),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.10), borderRadius: BorderRadius.circular(20)),
            child: Text(subtitle!, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
          ),
        ],
      ]),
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
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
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
                        if (b.sections > 0) Text('${bn(b.sections)}টি অধ্যায়', style: TextStyle(fontSize: 12, color: context.softText)),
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
  double? _progress; // সব অধ্যায় ডাউনলোডের অগ্রগতি
  bool _stop = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _stop = true;
    super.dispose();
  }

  Future<void> _refresh() async {
    final n = await _loadNames(widget.book.ben);
    if (mounted) setState(() => _names = n);
  }

  Future<void> _downloadAll() async {
    final hub = context.read<RemoteHub>();
    final base = _base(hub);
    final total = widget.book.sections;
    var done = 0;
    var next = 1;
    final found = <String, String>{};
    setState(() => _progress = 0);
    Future<void> worker() async {
      while (!_stop) {
        final n = next++;
        if (n > total) return;
        try {
          final d = await QuranService.instance.fetchJsonCached('hd_${widget.book.ben}_$n.json', _url(base, widget.book.ben, n));
          final nm = _sectionName(d, n);
          if (nm != null) found['$n'] = nm;
        } catch (_) {}
        done++;
        if (mounted) setState(() => _progress = done / total);
      }
    }

    await Future.wait([worker(), worker(), worker()]);
    await _saveNames(widget.book.ben, found);
    await _refresh();
    if (!mounted) return;
    setState(() => _progress = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(found.length >= total ? 'সব অধ্যায় অফলাইনের জন্য প্রস্তুত' : '${bn(found.length)}টি অধ্যায় এসেছে। ইন্টারনেট দেখে আবার চেষ্টা করুন।')));
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.book.sections > 0 ? widget.book.sections : 1;
    final complete = _names.length >= count;
    return Scaffold(
      appBar: AppBar(title: Text(widget.book.name)),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: count + 2,
        itemBuilder: (_, i) {
          if (i == 0) {
            return _Hero(arabic: widget.book.arName, title: widget.book.name, subtitle: '${bn(count)}টি অধ্যায়');
          }
          if (i == 1) {
            if (complete) return const SizedBox(height: 4);
            return Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: SoftCard(
                child: _progress != null
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('ডাউনলোড হচ্ছে… ${bn((_progress! * 100).round())}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: _progress, minHeight: 8)),
                      ])
                    : InkWell(
                        onTap: _downloadAll,
                        child: Row(children: [
                          const IconBadge(Icons.download_for_offline_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('সব অধ্যায়ের নাম ও বই অফলাইনে নিন', style: TextStyle(fontWeight: FontWeight.w800)),
                              Text('প্রায় ১০–১৫ MB ইন্টারনেট খরচ হবে (একবারই)', style: TextStyle(fontSize: 12, color: context.softText)),
                            ]),
                          ),
                        ]),
                      ),
              ),
            );
          }
          final n = i - 1;
          final en = _names['$n'];
          final bnName = bnChapterName(en, ben: widget.book.ben, n: n);
          final title = bnName ?? en ?? 'অধ্যায় ${bn(n)}';
          return Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: SoftCard(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  await Navigator.push(
                      context, MaterialPageRoute(builder: (_) => HadithListScreen(book: widget.book, section: n, count: count)));
                  _refresh();
                },
                child: Row(children: [
                  AyahBadge(bn(n)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, height: 1.4)),
                      if (bnName != null && en != null && en != bnName)
                        Text(en, style: TextStyle(fontSize: 11.5, color: context.softText)),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: context.softText),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HadithListScreen extends StatefulWidget {
  const HadithListScreen({super.key, required this.book, required this.section, required this.count});
  final HBook book;
  final int section, count;
  @override
  State<HadithListScreen> createState() => _HadithListScreenState();
}

class _HadithListScreenState extends State<HadithListScreen> {
  List<Map<String, dynamic>>? _items;
  String? _err;
  String? _en;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  // আরবি–বাংলা জোড়া লাগানো ও নম্বর দেখানো: arabicnumber (আরবি মূল নম্বর) থাকলে সেটাই, না থাকলে hadithnumber
  static String _key(Map h) {
    final a = '${h['arabicnumber'] ?? ''}';
    if (a.isNotEmpty && a != '0' && a != 'null') return a;
    return '${h['hadithnumber'] ?? ''}';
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
      final ben = _list(raw);
      final nm = _sectionName(raw, widget.section);
      if (nm != null) {
        _en = nm;
        _saveNames(widget.book.ben, {'${widget.section}': nm});
      }
      var ara = <String, String>{};
      if (widget.book.ara.isNotEmpty) {
        try {
          final a = _list(await q.fetchJsonCached('hd_${widget.book.ara}_${widget.section}.json', _url(base, widget.book.ara, widget.section)));
          ara = {for (final h in a) _key(h): '${h['text'] ?? ''}'};
        } catch (_) {}
      }
      for (final h in ben) {
        h['_ar'] = ara[_key(h)] ?? '';
      }
      if (ben.isEmpty) throw Exception('এই অধ্যায়ে হাদিস পাওয়া যায়নি');
      if (mounted) setState(() => _items = ben);
    } catch (e) {
      if (mounted) setState(() => _err = 'লোড করা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।\n(${'$e'.replaceAll('Exception: ', '')})');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = chapterTitle(_en, widget.section, ben: widget.book.ben);
    final shownTitle = title.isEmpty ? 'অধ্যায় ${bn(widget.section)}' : title;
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
          : _items == null
              ? const Center(child: CircularProgressIndicator())
              : Builder(builder: (context) {
                  final nq = _norm(_q);
                  final shown = nq.isEmpty
                      ? _items!
                      : RegExp(r'^[0-9]+$').hasMatch(nq)
                          ? _items!.where((h) => _HadithListScreenState._key(h) == nq).toList() // শুধু সংখ্যা লিখলে সেই নম্বরের হাদিস
                          : _items!.where((h) => _norm('${h['text'] ?? ''} ${h['_ar'] ?? ''}').contains(nq)).toList();
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 28),
                    itemCount: shown.length + 2,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return _Hero(
                          arabic: widget.book.arName,
                          title: shownTitle,
                          subtitle: 'অধ্যায় ${bn(widget.section)} • ${bn(_items!.length)}টি হাদিস',
                        );
                      }
                      if (i == 1) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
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
                        );
                      }
                      if (shown.isEmpty) return const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('কিছু পাওয়া যায়নি।')));
                      return _Card(book: widget.book, h: shown[i - 2]);
                    },
                  );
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
    final ar = '${h['_ar'] ?? ''}'.trim();
    final text = '${h['text'] ?? ''}'.trim();
    final an = '${h['arabicnumber'] ?? ''}';
    final numRaw = (an.isNotEmpty && an != '0' && an != 'null') ? an : '${h['hadithnumber'] ?? ''}';
    final numBn = bn(numRaw);
    final grades = ((h['grades'] as List?) ?? const [])
        .whereType<Map>()
        .map((g) => '${g['name'] ?? ''}: ${g['grade'] ?? ''}'.trim())
        .where((s) => s.length > 2)
        .toList();
    final source = '${book.name}, হাদিস নং $numBn';
    final share = [if (ar.isNotEmpty) ar, text, 'সূত্র: $source', if (grades.isNotEmpty) 'মান: ${grades.join(', ')}', AppInfo.name].join('\n\n');
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.gold.withOpacity(context.isDark ? 0.25 : 0.30)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(context.isDark ? 0.25 : 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 5, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Brand.gold, Brand.emeraldSoft]))),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 14, 8, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  AyahBadge(numBn, size: 38),
                  const SizedBox(width: 10),
                  Expanded(child: Text(source, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.accent))),
                  IconButton(
                    tooltip: 'কপি',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: share));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 20),
                  ),
                  IconButton(tooltip: 'শেয়ার', onPressed: () => Share.share(share), icon: const Icon(Icons.share_rounded, size: 20)),
                ]),
                if (ar.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: context.accent.withOpacity(0.07), borderRadius: BorderRadius.circular(16)),
                    child: Text(ar, textDirection: TextDirection.rtl, style: arabicStyle(21).copyWith(height: 2.0)),
                  ),
                ],
                const SizedBox(height: 10),
                Padding(padding: const EdgeInsets.only(right: 8), child: Text.rich(richHadith(context, text))),
                if (grades.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final g in grades)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: Brand.goldSoft, borderRadius: BorderRadius.circular(10)),
                        child: Text(g, style: const TextStyle(fontSize: 12, color: Brand.emeraldDeep, fontWeight: FontWeight.w700)),
                      ),
                  ]),
                ],
                const SizedBox(height: 12),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
