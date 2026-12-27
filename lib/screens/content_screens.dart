import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/boot.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// এডমিন প্যানেলে তৈরি "লেখা-পাতা" ফিচার
class ContentPageScreen extends StatelessWidget {
  const ContentPageScreen({super.key, required this.feature});
  final FeatureDef feature;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(feature.title)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(feature.body, style: const TextStyle(fontSize: 16.5, height: 1.9)),
          ],
        ),
      );
}

/// এডমিন প্যানেলে তৈরি "তালিকা" ফিচার (যেমন দোয়া, ৯৯ নাম) — আইটেমগুলো feature_items কালেকশনে থাকে।
class ContentListScreen extends StatefulWidget {
  const ContentListScreen({super.key, required this.feature});
  final FeatureDef feature;
  @override
  State<ContentListScreen> createState() => _ContentListScreenState();
}

class _ContentListScreenState extends State<ContentListScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    return Scaffold(
      appBar: AppBar(title: Text(widget.feature.title)),
      body: !hub.enabled
          ? const EmptyState(Icons.cloud_off_rounded, 'কনটেন্ট লোড করতে Firebase সংযোগ দরকার।')
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('feature_items')
                  .where('featureId', isEqualTo: widget.feature.id)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) return const EmptyState(Icons.error_outline_rounded, 'লোড করা যায়নি।');
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final items = snap.data!.docs.map((d) => d.data()).where((m) => m['active'] != false).toList()
                  ..sort((a, b) => ((a['order'] ?? 0) as num).compareTo((b['order'] ?? 0) as num));
                final shown = items.where((m) {
                  if (_q.isEmpty) return true;
                  return '${m['title']} ${m['subtitle']} ${m['body']} ${m['arabic']}'.contains(_q);
                }).toList();
                if (items.isEmpty) return const EmptyState(Icons.inbox_rounded, 'কনটেন্ট শীঘ্রই যুক্ত হবে।');
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                      child: TextField(
                        onChanged: (v) => setState(() => _q = v.trim()),
                        decoration: InputDecoration(
                          hintText: 'খুঁজুন...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: context.cardColor,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
                        itemCount: shown.length,
                        itemBuilder: (_, i) => _ItemCard(m: shown[i], index: i + 1),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.m, required this.index});
  final Map<String, dynamic> m;
  final int index;
  @override
  Widget build(BuildContext context) {
    final title = (m['title'] ?? '') as String;
    final arabic = (m['arabic'] ?? '') as String;
    final sub = (m['subtitle'] ?? '') as String;
    final body = (m['body'] ?? '') as String;
    final shareText = [if (arabic.isNotEmpty) arabic, if (title.isNotEmpty) title, if (body.isNotEmpty) body].join('\n\n');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                IconButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: shareText));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('কপি হয়েছে')));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
                IconButton(
                  onPressed: () {
                    Boot.track('shares');
                    Share.share('$shareText\n\n${AppInfo.shareLine}');
                  },
                  icon: const Icon(Icons.share_rounded, size: 20),
                ),
              ],
            ),
            if (arabic.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: Text(arabic, textDirection: TextDirection.rtl, style: arabicStyle(26)),
              ),
            if (sub.isNotEmpty) Text(sub, style: TextStyle(color: context.accent, fontWeight: FontWeight.w700)),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(body, style: const TextStyle(height: 1.7, fontSize: 15.5)),
            ],
          ],
        ),
      ),
    );
  }
}
