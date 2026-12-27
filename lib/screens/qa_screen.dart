import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// প্রশ্নোত্তর — শুধু এডমিন প্যানেল থেকে যুক্ত করা যাচাইকৃত প্রশ্ন ও উত্তর।
class QaScreen extends StatefulWidget {
  const QaScreen({super.key});
  @override
  State<QaScreen> createState() => _QaScreenState();
}

class _QaScreenState extends State<QaScreen> {
  String _q = '';
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final all = hub.qa;
    final cats = <String>{
      for (final m in all)
        if (((m['category'] ?? '') as String).trim().isNotEmpty) (m['category'] as String).trim()
    }.toList();
    final shown = all.where((m) {
      if (_cat.isNotEmpty && ((m['category'] ?? '') as String).trim() != _cat) return false;
      if (_q.isEmpty) return true;
      return '${m['question']} ${m['answer']} ${m['references']}'.contains(_q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('প্রশ্নোত্তর')),
      body: !hub.enabled
          ? const EmptyState(Icons.cloud_off_rounded, 'প্রশ্নোত্তর দেখতে Firebase সংযোগ দরকার।')
          : all.isEmpty
              ? const EmptyState(Icons.forum_rounded, 'প্রশ্নোত্তর শীঘ্রই যুক্ত হবে।')
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                      child: TextField(
                        onChanged: (v) => setState(() => _q = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'প্রশ্ন খুঁজুন...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: context.cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    if (cats.isNotEmpty)
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: ChoiceChip(label: const Text('সব'), selected: _cat.isEmpty, onSelected: (_) => setState(() => _cat = '')),
                            ),
                            for (final c in cats)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: ChoiceChip(label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: shown.isEmpty
                          ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি।')
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                              itemCount: shown.length,
                              itemBuilder: (_, i) => _QaCard(m: shown[i]),
                            ),
                    ),
                  ],
                ),
    );
  }
}

class _QaCard extends StatelessWidget {
  const _QaCard({required this.m});
  final Map<String, dynamic> m;
  @override
  Widget build(BuildContext context) {
    final q = (m['question'] ?? '') as String;
    final a = (m['answer'] ?? '') as String;
    final refs = (m['references'] ?? '') as String;
    final cat = (m['category'] ?? '') as String;
    final text = '$q\n\n$a${refs.isNotEmpty ? '\n\nসূত্র: $refs' : ''}\n\n${AppInfo.shareLine}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Text(q, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.5)),
            subtitle: cat.isEmpty ? null : Text(cat, style: TextStyle(fontSize: 12, color: context.accent)),
            children: [
              Text(a, style: const TextStyle(fontSize: 15.5, height: 1.85)),
              if (refs.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('সূত্র: $refs', style: TextStyle(fontSize: 12.5, color: context.softText, height: 1.6)),
              ],
              const SizedBox(height: 6),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: text));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('কপি'),
                  ),
                  TextButton.icon(
                    onPressed: () => Share.share(text),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('শেয়ার'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
