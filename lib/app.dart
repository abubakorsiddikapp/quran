import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/theme.dart';
import 'screens/data_gate.dart';
import 'screens/hadith_screen.dart';
import 'screens/home_screen.dart';
import 'screens/more_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/permission_gate.dart';
import 'screens/qa_screen.dart';
import 'screens/quran_list_screen.dart';
import 'services/ads.dart';
import 'services/boot.dart';
import 'services/prefs.dart';
import 'services/remote.dart';
import 'widgets/mini_player.dart';

/// ট্যাব বদলানোর জন্য (হোম থেকে "সব ফিচার" ইত্যাদিতে যেতে)
final ValueNotifier<int> appTab = ValueNotifier<int>(0);

/// হোম থেকে "আরও" ট্যাবে কোন বিভাগ খুলবে (null = কিছু না)
final ValueNotifier<String?> moreCategory = ValueNotifier<String?>(null);

class NoorApp extends StatelessWidget {
  const NoorApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.themeMode,
      builder: (context, child) => AppBackdrop(child: child ?? const SizedBox.shrink()),
      home: const Gate(),
    );
  }
}

/// রক্ষণাবেক্ষণ মোড ও জোর-করে-আপডেট পর্দা, না হলে মূল অ্যাপ।
class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    final hub = context.watch<RemoteHub>();
    if (hub.maintenance) {
      return _Blocker(
        icon: Icons.build_circle_rounded,
        title: 'রক্ষণাবেক্ষণ চলছে',
        text: hub.maintenanceMsg,
      );
    }
    if (hub.minBuild > Boot.buildNumber) {
      return _Blocker(
        icon: Icons.system_update_rounded,
        title: 'নতুন আপডেট প্রয়োজন',
        text: 'অ্যাপটি চালিয়ে যেতে অনুগ্রহ করে সর্বশেষ সংস্করণে আপডেট করুন।',
        buttonText: 'আপডেট করুন',
        onTap: () {
          if (hub.updateUrl.isNotEmpty) {
            launchUrl(Uri.parse(hub.updateUrl), mode: LaunchMode.externalApplication);
          }
        },
      );
    }
    if (!context.watch<AppSettings>().onboarded) return const OnboardingScreen();
    return const PermissionGate(child: DataGate(child: Shell()));
  }
}

class _Blocker extends StatelessWidget {
  const _Blocker({required this.icon, required this.title, required this.text, this.buttonText, this.onTap});
  final IconData icon;
  final String title, text;
  final String? buttonText;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: Brand.heroGradient),
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 72, color: Brand.gold),
                const SizedBox(height: 20),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.6)),
                if (buttonText != null) ...[
                  const SizedBox(height: 28),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night),
                    onPressed: onTap,
                    child: Text(buttonText!),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  static const _screens = <Widget>[
    HomeScreen(),
    QuranListScreen(),
    HadithScreen(),
    QaScreen(),
    MoreScreen(),
  ];
  static const _adKeys = ['home', 'quran', 'hadith', 'qa', 'more'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: appTab,
      builder: (context, tab, _) => PopScope(
        canPop: tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) appTab.value = 0; // অন্য ট্যাব থেকে ব্যাক করলে হোমে ফেরা
        },
        child: Scaffold(
        body: Column(
          children: [
            Expanded(child: IndexedStack(index: tab, children: _screens)),
            const MiniPlayer(),
            AdSlot(slot: 'tab_${_adKeys[tab]}', sticky: true),
          ],
        ),
        bottomNavigationBar: _PremiumNav(index: tab, onTap: (i) => appTab.value = i),
      )),
    );
  }
}


/// নিচের প্রিমিয়াম নেভিগেশন বার: ওপরে সোনালি গ্রেডিয়েন্ট রেখা, নির্বাচিত ট্যাবে সোনালি বৃত্ত।
class _PremiumNav extends StatelessWidget {
  const _PremiumNav({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;
  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'হোম'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'কুরআন'),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'হাদিস'),
    (Icons.forum_outlined, Icons.forum_rounded, 'প্রশ্নোত্তর'),
    (Icons.apps_outlined, Icons.apps_rounded, 'আরও'),
  ];
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: dark ? const [Color(0xFF0F3A2F), Color(0xFF071E18)] : const [Colors.white, Color(0xFFF4EEDC)]),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: Brand.gold.withAlpha(dark ? 120 : 160), width: 1.2)),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(dark ? 140 : 36), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          if (i != index) HapticFeedback.selectionClick();
                          onTap(i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOut,
                                width: i == index ? 60 : 42,
                                height: 36,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(17),
                                  gradient: i == index ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF6DC8E), Color(0xFFD9A63E)]) : null,
                                  boxShadow: i == index ? [BoxShadow(color: Brand.gold.withAlpha(90), blurRadius: 12)] : null,
                                ),
                                child: Icon(i == index ? _items[i].$2 : _items[i].$1, size: 23, color: i == index ? Brand.night : (dark ? const Color(0xFFE3EFEA) : Colors.black54)),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _items[i].$3,
                                style: TextStyle(fontSize: 11.5, fontWeight: i == index ? FontWeight.w800 : FontWeight.w600, color: i == index ? (dark ? Brand.gold : Brand.emerald) : (dark ? const Color(0xFFE3EFEA) : Colors.black54)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
