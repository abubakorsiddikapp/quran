import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../hub/data_namaz.dart';
import '../hub/hub_model.dart';
import '../hub/hub_screen.dart';
import '../services/remote.dart';

/// নামাজ শিক্ষা — অ্যাপের ভেতরের পূর্ণ গাইড; এডমিন প্যানেলের পাঠ (config/app → namazShikkha) থাকলে অতিরিক্ত ট্যাবে আসে।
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
    final list = lessons(context.watch<RemoteHub>());
    if (list.isEmpty) return HubScreen(kNamazHub);
    final extra = HT('অতিরিক্ত পাঠ', [
      HS('cards', [
        for (var i = 0; i < list.length; i++) HI('adm_$i', list[i]['title']!, pts: [list[i]['text']!]),
      ]),
    ]);
    return HubScreen(HubDef(
      id: kNamazHub.id,
      title: kNamazHub.title,
      sub: kNamazHub.sub,
      arTitle: kNamazHub.arTitle,
      heroLabel: kNamazHub.heroLabel,
      heroAr: kNamazHub.heroAr,
      heroMn: kNamazHub.heroMn,
      heroRef: kNamazHub.heroRef,
      stats: kNamazHub.stats,
      note: kNamazHub.note,
      tabs: [...kNamazHub.tabs, extra],
    ));
  }
}
