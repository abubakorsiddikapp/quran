import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

/// নামাজ শিক্ষা — পাঠগুলো এডমিন প্যানেল থেকে যোগ হয় (config/app → namazShikkha)।
/// প্রতিটি পাঠ: {"title": "...", "text": "..."}। কনটেন্ট না থাকলে "শীঘ্রই আসছে" দেখায়।
class NamazShikkhaScreen extends StatelessWidget {
  const NamazShikkhaScreen({super.key});

  static List<Map<String, String>> lessons(RemoteHub hub) {
    final raw = hub.config['namazShikkha'];
    if (raw is! List) return [];
    return [
      for (final e in raw)
        if (e is Map && '${e['title'] ?? ''}'.trim().isNotEmpty)
          {'title': '${e['title']}'.trim(), 'text': '${e['text'] ?? ''}'.trim()}
    ];
  }

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    final list = lessons(hub);
    return Scaffold(
      appBar: AppBar(title: const Text('নামাজ শিক্ষা')),
      body: list.isEmpty
          ? const EmptyState(Icons.school_rounded, 'নামাজ শিক্ষার পাঠ শীঘ্রই যুক্ত হবে, ইনশাআল্লাহ।')
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final l = list[i];
                return SoftCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _LessonScreen(title: l['title']!, text: l['text']!))),
                  child: Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.gold.withOpacity(0.16), border: Border.all(color: Brand.gold.withOpacity(0.6))),
                      child: Text(bn(i + 1), style: TextStyle(fontWeight: FontWeight.w800, color: context.accent)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l['title']!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.3))),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                );
              },
            ),
    );
  }
}

class _LessonScreen extends StatelessWidget {
  const _LessonScreen({required this.title, required this.text});
  final String title, text;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
          children: [
            SelectableText(text.isEmpty ? 'এই পাঠের লেখা শীঘ্রই যুক্ত হবে।' : text, style: const TextStyle(fontSize: 17, height: 1.85)),
          ],
        ),
      );
}
