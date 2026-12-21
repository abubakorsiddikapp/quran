import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'calendar_screen.dart';
import 'features_screen.dart';
import 'library_screen.dart';
import 'prayer_screen.dart';
import 'qibla_screen.dart';
import 'tasbih_screen.dart';
import 'zakat_screen.dart';

/// আরও — নামাজ, ইবাদতের টুল, সব ফিচার ও বই।
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Widget tile(IconData i, String t, String s, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            onTap: onTap,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconBadge(i, size: 42),
              title: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(s, style: const TextStyle(fontSize: 12.5)),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('আরও')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const SectionTitle('ইবাদত'),
          tile(Icons.access_time_rounded, 'নামাজের সময়', 'দৈনিক সময়সূচী, আজান ও নোটিফিকেশন', () => go(const PrayerScreen())),
          tile(Icons.explore_rounded, 'কিবলা', 'কম্পাস', () => go(const QiblaScreen())),
          tile(Icons.touch_app_rounded, 'তাসবীহ', 'ডিজিটাল কাউন্টার', () => go(const TasbihScreen())),
          tile(Icons.calendar_month_rounded, 'ক্যালেন্ডার', 'হিজরি ও বিশেষ দিন', () => go(const CalendarScreen())),
          tile(Icons.calculate_rounded, 'যাকাত হিসাব', 'সহজে হিসাব করুন', () => go(const ZakatScreen())),
          tile(Icons.bookmarks_rounded, 'সংরক্ষিত আয়াত', 'বুকমার্ক করা সব আয়াত', () => go(const BookmarksScreen())),
          tile(Icons.local_library_rounded, 'ইসলামিক বই', 'পড়ার জন্য বইয়ের সংগ্রহ', () => go(const LibraryScreen())),
          tile(Icons.grid_view_rounded, 'সব ফিচার', 'দোয়া, আসমাউল হুসনা ও আরও', () => go(const FeaturesScreen())),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                const Text(AppInfo.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text(AppInfo.credit, style: TextStyle(fontSize: 12.5, color: context.softText, letterSpacing: .5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
