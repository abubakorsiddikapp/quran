import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../services/prefs.dart';

/// প্রথমবার অ্যাপ খুললে তিনটি পাতার স্বাগতম।
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _c = PageController();
  int _i = 0;

  static const _pages = [
    (Icons.menu_book_rounded, 'কুরআন', 'আরবি, বাংলা অনুবাদ ও শব্দার্থ একসাথে। পছন্দের ক্বারীর তিলাওয়াত শুনুন, গতি নিজের মতো ঠিক করুন, শব্দে শব্দে হাইলাইট দেখুন।'),
    (Icons.auto_stories_rounded, 'হাদিস ও বই', 'সহীহ বুখারী ও সহীহ মুসলিম অধ্যায় ধরে পড়ুন। ইসলামিক বইয়ের সংগ্রহ আর প্রশ্নোত্তরও পাবেন।'),
    (Icons.access_time_filled_rounded, 'নামাজ ও আজান', 'আপনার এলাকার নামাজের সময়, কিবলা, তাসবীহ ও ক্যালেন্ডার। ওয়াক্ত হলে আজান বাজবে, প্রতিদিন একটি আয়াতও পেতে পারেন।'),
  ];

  @override
  Widget build(BuildContext context) {
    final last = _i == _pages.length - 1;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Brand.heroGradient),
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.read<AppSettings>().onboarded = true,
                child: const Text('এড়িয়ে যান', style: TextStyle(color: Colors.white70)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _c,
                itemCount: _pages.length,
                onPageChanged: (v) => setState(() => _i = v),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Brand.gold.withOpacity(0.16),
                          border: Border.all(color: Brand.gold.withOpacity(0.7), width: 2),
                        ),
                        child: Icon(p.$1, size: 56, color: Brand.gold),
                      ),
                      const SizedBox(height: 32),
                      Text(p.$2, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      Text(p.$3, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.7)),
                    ]),
                  );
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == _i ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: i == _i ? Brand.gold : Colors.white30, borderRadius: BorderRadius.circular(8)),
                ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 28),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, padding: const EdgeInsets.symmetric(vertical: 16)),
                  onPressed: () {
                    if (last) {
                      context.read<AppSettings>().onboarded = true;
                    } else {
                      _c.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                    }
                  },
                  child: Text(last ? 'শুরু করুন' : 'পরের পাতা', style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
