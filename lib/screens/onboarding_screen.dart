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

  static const _pages = <_Pg>[
    _Pg(Icons.favorite_rounded, 'আসসালামু আলাইকুম', 'কুরআন ও হাদিসের পথে আপনাকে স্বাগতম',
        'এই অ্যাপটা বানানো হয়েছে যেন আপনার প্রতিদিনের ইবাদত একটু সহজ হয় — কুরআন পড়া, নামাজের সময় জানা, হাদিস পড়া, সবকিছু এক জায়গায়। চলুন, দ্রুত একটু ঘুরে দেখে নিই।', [
      (Icons.menu_book_rounded, 'কুরআন, হাদিস ও দোয়া এক অ্যাপে'),
      (Icons.nightlight_round, 'নামাজের সময় ও আজান'),
      (Icons.wifi_off_rounded, 'একবার নামিয়ে নিলে অফলাইনেও পড়া যায়'),
    ]),
    _Pg(Icons.menu_book_rounded, 'কুরআন', 'পড়ুন, শুনুন, মুখস্থ করুন',
        'আরবির নিচেই বাংলা অনুবাদ আর শব্দে শব্দে অর্থ। পছন্দের ক্বারীর তিলাওয়াত শুনুন, নিজের মতো ধীরে বা দ্রুত করে নিন, আর যে শব্দটা পড়া হচ্ছে সেটা হাইলাইট হতে দেখুন।', [
      (Icons.headphones_rounded, 'গতি ও ঘুমের টাইমারসহ তিলাওয়াত'),
      (Icons.auto_stories_rounded, 'হিফজ মোডে বারবার শুনে মুখস্থ'),
      (Icons.event_available_rounded, 'নিজের মতো খতমের পরিকল্পনা'),
    ]),
    _Pg(Icons.local_library_rounded, 'হাদিস ও জ্ঞান', 'অধ্যায় ধরে সহজে খুঁজে পড়ুন',
        'বুখারী, মুসলিম, তিরমিজি ও আবু দাউদ — অধ্যায় অনুযায়ী সাজানো, আরবি ও বাংলা পাশাপাশি। হাদিসের নম্বর লিখেই সরাসরি খুঁজে নিতে পারবেন। চাইলে ইসলামিক বই পড়ুন বা প্রশ্ন করে জেনে নিন।', [
      (Icons.search_rounded, 'নম্বর বা শব্দ দিয়ে খোঁজা'),
      (Icons.category_rounded, 'বিষয় ধরে আয়াত পড়া'),
      (Icons.forum_rounded, 'প্রশ্নোত্তর ও ইসলামিক বই'),
    ]),
    _Pg(Icons.access_time_filled_rounded, 'নামাজ ও আজান', 'কোনো ওয়াক্ত যেন ছুটে না যায়',
        'আপনার এলাকার হিসাবে নামাজের সঠিক সময় দেখাবে, ওয়াক্ত হলে আজান বাজবে। কিবলার দিকও দেখে নিতে পারবেন। এজন্য এখন আপনার কাছে নোটিফিকেশন ও লোকেশনের অনুমতি চাইব।', [
      (Icons.volume_up_rounded, 'ওয়াক্ত হলে পুরো আজান'),
      (Icons.explore_rounded, 'কিবলা কম্পাস ও কাছের মসজিদ'),
      (Icons.checklist_rounded, 'নামাজের ট্র্যাকার'),
    ]),
    _Pg(Icons.spa_rounded, 'প্রতিদিনের আমল', 'ছোট ছোট অভ্যাসই বড় হয়ে ওঠে',
        'তাসবীহ গুনুন, যাকাত ও মীরাসের হিসাব করুন, ইসলামিক ক্যালেন্ডারে বিশেষ দিনগুলো দেখুন। প্রতিদিনের পড়ার লক্ষ্য ঠিক করলে অ্যাপ হিসাব রাখবে, আর রোজ একটি আয়াত নোটিফিকেশনেও পাবেন।', [
      (Icons.touch_app_rounded, 'তাসবীহ কাউন্টার'),
      (Icons.calculate_rounded, 'যাকাত ও মীরাস ক্যালকুলেটর'),
      (Icons.local_fire_department_rounded, 'দৈনিক লক্ষ্য ও ধারাবাহিকতা'),
    ]),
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
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height * 0.62),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Brand.gold.withOpacity(0.16),
                            border: Border.all(color: Brand.gold.withOpacity(0.7), width: 2),
                            boxShadow: [BoxShadow(color: Brand.gold.withOpacity(0.25), blurRadius: 24)],
                          ),
                          child: Icon(p.icon, size: 50, color: Brand.gold),
                        ),
                        const SizedBox(height: 24),
                        Text(p.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(p.tag, textAlign: TextAlign.center, style: const TextStyle(color: Brand.gold, fontSize: 14.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 14),
                        Text(p.body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 15.5, height: 1.75)),
                        const SizedBox(height: 20),
                        for (final pt in p.points)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.07), borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.gold.withOpacity(0.25))),
                            child: Row(children: [
                              Icon(pt.$1, color: Brand.gold, size: 20),
                              const SizedBox(width: 12),
                              Expanded(child: Text(pt.$2, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600))),
                            ]),
                          ),
                      ]),
                    ),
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
                  child: Text(last ? 'শুরু করি' : 'পরের পাতা', style: const TextStyle(fontSize: 16)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Pg {
  const _Pg(this.icon, this.title, this.tag, this.body, this.points);
  final IconData icon;
  final String title, tag, body;
  final List<(IconData, String)> points;
}
