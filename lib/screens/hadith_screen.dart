import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../services/remote.dart';
import '../widgets/common.dart';
import 'hadith_books_screen.dart';

/// হাদিস লাইব্রেরি — এডমিন প্যানেলে যাচাইকৃত সূত্রসহ যুক্ত করা হাদিস।
/// (পূর্ণ সংকলন ডেটা যাচাই ও লাইসেন্স দেখে পরবর্তী ধাপে যুক্ত হবে।)
class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});
  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  String _q = '';
  String _col = '';

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final all = hub.hadiths;
    final cols = <String>{
      for (final m in all)
        if (((m['collection'] ?? '') as String).trim().isNotEmpty) (m['collection'] as String).trim()
    }.toList();
    final shown = all.where((m) {
      if (_col.isNotEmpty && ((m['collection'] ?? '') as String).trim() != _col) return false;
      if (_q.isEmpty) return true;
      return '${m['text']} ${m['arabic']} ${m['source']} ${m['narrator']}'.contains(_q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('হাদিস')),
      body: Column(children: [
        const BooksEntryCard(),
        Expanded(child: !hub.enabled
          ? const EmptyState(Icons.cloud_off_rounded, 'হাদিস দেখতে Firebase সংযোগ দরকার।')
          : all.isEmpty
              ? const EmptyState(Icons.auto_stories_rounded, 'হাদিস শীঘ্রই যুক্ত হবে।')
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: TextField(
                        onChanged: (v) => setState(() => _q = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'হাদিস খুঁজুন...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: context.cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    if (cols.isNotEmpty)
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: ChoiceChip(label: const Text('সব'), selected: _col.isEmpty, onSelected: (_) => setState(() => _col = '')),
                            ),
                            for (final c in cols)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: ChoiceChip(label: Text(c), selected: _col == c, onSelected: (_) => setState(() => _col = c)),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: shown.isEmpty
                          ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি।')
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: shown.length,
                              itemBuilder: (_, i) => _HadithItem(m: shown[i]),
                            ),
                    ),
                  ],
                )),
      ]),
    );
  }
}

class _HadithItem extends StatelessWidget {
  const _HadithItem({required this.m});
  final Map<String, dynamic> m;
  @override
  Widget build(BuildContext context) {
    final ar = (m['arabic'] ?? '') as String;
    final text = (m['text'] ?? '') as String;
    final narrator = (m['narrator'] ?? '') as String;
    final source = (m['source'] ?? '') as String;
    final grade = (m['grade'] ?? '') as String;
    final share = [if (ar.isNotEmpty) ar, text, if (narrator.isNotEmpty) 'বর্ণনাকারী: $narrator', if (source.isNotEmpty) 'সূত্র: $source', if (grade.isNotEmpty) 'মান: $grade', AppInfo.name]
        .join('\n\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ar.isNotEmpty)
              Align(alignment: Alignment.centerRight, child: Text(ar, textDirection: TextDirection.rtl, style: arabicStyle(22))),
            if (ar.isNotEmpty) const SizedBox(height: 10),
            Text(text, style: const TextStyle(fontSize: 15.5, height: 1.85)),
            if (narrator.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('বর্ণনাকারী: $narrator', style: TextStyle(fontSize: 13, color: context.softText)),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (source.isNotEmpty) Text(source, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: context.accent)),
                if (grade.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Brand.goldSoft, borderRadius: BorderRadius.circular(8)),
                    child: Text(grade, style: const TextStyle(fontSize: 12, color: Brand.emeraldDeep, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: share));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('কপি'),
                ),
                TextButton.icon(onPressed: () => Share.share(share), icon: const Icon(Icons.share_rounded, size: 18), label: const Text('শেয়ার')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
