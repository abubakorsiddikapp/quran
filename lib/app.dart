import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/theme.dart';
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
    return const PermissionGate(child: Shell());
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
            BannerAdWidget(screen: _adKeys[tab]),
          ],
        ),
        extendBody: false,
        bottomNavigationBar: _GlassNav(
          child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => appTab.value = i,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'হোম'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'কুরআন'),
            NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: 'হাদিস'),
            NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum_rounded), label: 'প্রশ্নোত্তর'),
            NavigationDestination(icon: Icon(Icons.apps_outlined), selectedIcon: Icon(Icons.apps_rounded), label: 'আরও'),
          ],
        )),
      )),
    );
  }
}


/// নিচের ভাসমান গ্লাস নেভিগেশন বার (গাঢ় মোডে ঝাপসা কাঁচের মতো)।
class _GlassNav extends StatelessWidget {
  const _GlassNav({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (!context.isDark) {
      return DecoratedBox(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Brand.hairline, width: 1))),
        child: child,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x33FFFFFF), Color(0x14FFFFFF)]),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withAlpha(56)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
