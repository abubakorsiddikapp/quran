import 'package:flutter/material.dart';

class SurahMeta {
  final int n;
  final String ar;
  final String bn;
  final String meaning;
  final int ayahs;
  final bool meccan;
  const SurahMeta(this.n, this.ar, this.bn, this.meaning, this.ayahs, this.meccan);

  factory SurahMeta.fromJson(Map<String, dynamic> j) => SurahMeta(
        j['n'] as int,
        j['ar'] as String,
        j['bn'] as String,
        j['mean'] as String,
        j['ayahs'] as int,
        j['type'] == 'M',
      );
}

class JuzStart {
  final int juz, surah, ayah;
  const JuzStart(this.juz, this.surah, this.ayah);
}

class Ayah {
  final int n; // সূরার ভেতরে নম্বর
  final String ar;
  final String bn;
  const Ayah(this.n, this.ar, this.bn);
}

class WbwWord {
  final String ar;
  final String meaning;
  const WbwWord(this.ar, this.meaning);
}

class Reciter {
  final String id;
  final String name;
  const Reciter(this.id, this.name);
}

/// ফিচার: কোনটি ব্যবহারকারীকে দেখানো হবে তা এডমিন প্যানেল থেকে নিয়ন্ত্রিত।
/// kind = builtin | page | list | link
class FeatureDef {
  final String id;
  final String title;
  final String subtitle;
  final String icon;
  final String category;
  final String kind;
  final bool enabled;
  final int order;
  final bool onHome;
  final String body; // page এর লেখা অথবা link এর URL
  const FeatureDef({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.icon = 'star',
    this.category = 'অন্যান্য',
    this.kind = 'builtin',
    this.enabled = true,
    this.order = 100,
    this.onHome = false,
    this.body = '',
  });

  factory FeatureDef.fromMap(String id, Map<String, dynamic> m) => FeatureDef(
        id: id,
        title: (m['title'] ?? '') as String,
        subtitle: (m['subtitle'] ?? '') as String,
        icon: (m['icon'] ?? 'star') as String,
        category: (m['category'] ?? 'অন্যান্য') as String,
        kind: (m['kind'] ?? 'builtin') as String,
        enabled: (m['enabled'] ?? true) as bool,
        order: ((m['order'] ?? 100) as num).toInt(),
        onHome: (m['onHome'] ?? false) as bool,
        body: (m['body'] ?? '') as String,
      );
}

class NoticeItem {
  final String id;
  final String title;
  final String body;
  final DateTime? at;
  const NoticeItem(this.id, this.title, this.body, this.at);
}

const iconMap = <String, IconData>{
  'menu_book': Icons.menu_book_rounded,
  'explore': Icons.explore_rounded,
  'touch_app': Icons.touch_app_rounded,
  'mosque': Icons.mosque_rounded,
  'calendar': Icons.calendar_month_rounded,
  'calculate': Icons.calculate_rounded,
  'star': Icons.star_rounded,
  'favorite': Icons.favorite_rounded,
  'book': Icons.auto_stories_rounded,
  'language': Icons.language_rounded,
  'info': Icons.info_rounded,
  'link': Icons.link_rounded,
  'article': Icons.article_rounded,
  'notifications': Icons.notifications_rounded,
  'shield': Icons.shield_rounded,
  'dua': Icons.volunteer_activism_rounded,
  'water': Icons.water_drop_rounded,
  'moon': Icons.nightlight_round,
  'time': Icons.access_time_rounded,
  'list': Icons.format_list_bulleted_rounded,
};

IconData iconFor(String name) => iconMap[name] ?? Icons.star_rounded;
