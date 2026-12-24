import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// ইসলামিক বই — অ্যাডমিন প্যানেল থেকে যুক্ত করা বই (পড়ার লিংক/PDF)।
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _q = '';
  String _cat = '';

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final all = hub.books;
    final cats = {for (final b in all) if ('${b['category'] ?? ''}'.trim().isNotEmpty) '${b['category']}'.trim()}.toList();
    final list = all.where((b) {
      if (_cat.isNotEmpty && '${b['category'] ?? ''}'.trim() != _cat) return false;
      if (_q.isEmpty) return true;
      return '${b['title']} ${b['author']} ${b['description']}'.contains(_q);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('ইসলামিক বই')),
      body: !hub.enabled
          ? const EmptyState(Icons.cloud_off_rounded, 'বই দেখতে Firebase সংযোগ দরকার।')
          : all.isEmpty
              ? const EmptyState(Icons.local_library_rounded, 'বই শীঘ্রই যুক্ত হবে।')
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                    child: TextField(
                      onChanged: (v) => setState(() => _q = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'বই বা লেখকের নাম সার্চ করুন...',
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
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        children: [
                          for (final c in ['', ...cats])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(label: Text(c.isEmpty ? 'সব' : c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                            ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: list.isEmpty
                        ? const EmptyState(Icons.search_off_rounded, 'কিছু পাওয়া যায়নি।')
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                            itemCount: list.length,
                            itemBuilder: (_, i) {
                              final b = list[i];
                              final url = '${b['url'] ?? ''}'.trim();
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: SoftCard(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      const IconBadge(Icons.menu_book_rounded),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          Text('${b['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                          if ('${b['author'] ?? ''}'.isNotEmpty)
                                            Text('${b['author']}', style: TextStyle(fontSize: 13, color: context.softText)),
                                        ]),
                                      ),
                                    ]),
                                    if ('${b['description'] ?? ''}'.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text('${b['description']}', style: const TextStyle(fontSize: 14.5, height: 1.7)),
                                    ],
                                    if (url.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      FilledButton.icon(
                                        onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                                        label: const Text('বইটি খুলুন'),
                                      ),
                                    ],
                                  ]),
                                ),
                              );
                            },
                          ),
                  ),
                ]),
    );
  }
}
