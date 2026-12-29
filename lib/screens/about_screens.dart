import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/boot.dart';
import '../services/remote.dart';
import '../widgets/common.dart';

Widget _hero(BuildContext context, {required Widget top, required String title, String? sub}) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      decoration: BoxDecoration(
        gradient: Brand.heroGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Brand.gold.withAlpha(90)),
        boxShadow: [BoxShadow(color: Brand.emerald.withAlpha(70), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(children: [
        top,
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        if (sub != null) ...[
          const SizedBox(height: 6),
          Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
        ],
      ]),
    );

// ------------------------------------------------------------------ অ্যাপ সম্পর্কে
class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  static const _groups = <(String, IconData, List<(String, String)>)>[
    ('কুরআন', Icons.menu_book_rounded, [
      ('১১৪ সূরার আরবি ও বাংলা অনুবাদ', 'তাইসিরুল কুরআন ও মুহিউদ্দীন খান — সংস্করণ নিজে বেছে নিন'),
      ('শব্দে শব্দে অর্থ', 'প্রতিটি আরবি শব্দের নিচে বাংলা অর্থ'),
      ('বাংলা উচ্চারণ', 'আয়াতের নিচে উচ্চারণ দেখা ও লুকানো যায়'),
      ('অডিও তিলাওয়াত', 'একাধিক ক্বারী, গতি নিয়ন্ত্রণ, মিনি প্লেয়ার'),
      ('অফলাইনে পড়া', 'সব সূরা ফোনে নামিয়ে ইন্টারনেট ছাড়াই পড়ুন'),
      ('বুকমার্ক ও দ্রুত স্ক্রল', 'পছন্দের আয়াত সংরক্ষণ, সূরার ভেতরে টেনে দ্রুত যাওয়া'),
      ('পড়ার ধরন', 'আয়াত, শব্দ ও পাঠ (পেজ) মোড'),
    ]),
    ('নামাজ ও সময়', Icons.access_time_filled_rounded, [
      ('নামাজের সময়সূচী', 'আপনার লোকেশন অনুযায়ী, হানাফী/অন্য মাযহাবের আসর'),
      ('আজান ও নোটিফিকেশন', 'ওয়াক্ত হলে নিজে থেকে আজান'),
      ('কিবলা কম্পাস', 'আপনার অবস্থান থেকে কাবার দিক'),
      ('হিজরি ক্যালেন্ডার', 'চাঁদ দেখা অনুযায়ী তারিখ সংশোধন'),
      ('সূরা অ্যালার্ম', 'নির্দিষ্ট সময়ে পছন্দের সূরা বাজবে'),
    ]),
    ('ইবাদত ও শিক্ষা', Icons.volunteer_activism_rounded, [
      ('হাদিস', 'হাদিসের বই ও অধ্যায় অনুযায়ী পড়া'),
      ('দোয়া, কালেমা ও আসমাউল হুসনা', 'আরবি, উচ্চারণ ও অর্থসহ'),
      ('ডিজিটাল তাসবীহ', 'লক্ষ্য নির্ধারণ, ভাইব্রেশন ও দৈনিক হিসাব'),
      ('হজ গাইড ও ট্র্যাকার', 'অ্যানিমেটেড রুট ম্যাপ ও ধাপে ধাপে চেকলিস্ট'),
      ('যাকাত ক্যালকুলেটর', 'সহজে যাকাতের হিসাব'),
      ('নামাজ শিক্ষা, কুইজ ও প্রশ্নোত্তর', 'দৈনন্দিন ইসলামিক জ্ঞান'),
      ('আজকের আয়াত ও খতম ট্র্যাকার', 'প্রতিদিনের তিলাওয়াতের লক্ষ্য ও ধারাবাহিকতা'),
    ]),
    ('অ্যাপের অভিজ্ঞতা', Icons.auto_awesome_rounded, [
      ('দিন/রাত থিম', 'চোখের আরামের জন্য ডার্ক মোড'),
      ('আরবি ফন্ট ও আকার', 'পছন্দমতো ফন্ট ও সাইজ'),
      ('নোটিশ ও আপডেট', 'নতুন ঘোষণা সরাসরি অ্যাপে'),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('অ্যাপ সম্পর্কে'),
          Text('অ্যাপে যা যা পাচ্ছেন', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
        children: [
          _hero(
            context,
            top: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.gold, width: 2.5), boxShadow: [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 18)]),
              child: ClipOval(child: Image.asset('assets/icon/cover.png', fit: BoxFit.cover)),
            ),
            title: AppInfo.name,
            sub: '${AppInfo.tagline}\nসংস্করণ ${bn(Boot.version)}',
          ),
          for (final g in _groups) ...[
            SectionTitle(g.$1),
            SoftCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Column(children: [
                for (final f in g.$3)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconBadge(g.$2, size: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                          const SizedBox(height: 2),
                          Text(f.$2, style: TextStyle(fontSize: 12.5, height: 1.45, color: context.softText)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 18),
          Center(child: Text(AppInfo.credit, style: TextStyle(color: context.softText, fontSize: 12))),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ ডেভেলপার সম্পর্কে
class DeveloperScreen extends StatelessWidget {
  const DeveloperScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('লিংকটি খোলা যায়নি')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<RemoteHub>().sub('developer');
    String g(String k) => ((d[k] ?? '') as String).trim();
    final name = g('name'), address = g('address'), email = g('email'), wa = g('whatsapp'), photo = g('photo'), fb = g('facebook');
    final edu = [
      for (final e in (d['education'] is List ? d['education'] as List : const []))
        if (e is Map) Map<String, dynamic>.from(e)
    ];
    final initials = name.split(RegExp(r'[ .]+')).where((e) => e.isNotEmpty).map((e) => e[0].toUpperCase()).take(3).join();

    Widget avatar = Container(
      color: Brand.emerald.withAlpha(120),
      alignment: Alignment.center,
      child: Text(initials.isEmpty ? 'ASB' : initials, style: const TextStyle(color: Brand.gold, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1)),
    );
    if (photo.isNotEmpty) {
      avatar = Image.network(photo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => avatar, loadingBuilder: (c, w, p) => p == null ? w : const Center(child: CircularProgressIndicator(strokeWidth: 2)));
    }

    Widget info(IconData i, String label, String value, {VoidCallback? onTap, Widget? trailing}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SoftCard(
            onTap: onTap,
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFF1E8A63), Color(0xFF15634A)])),
                child: Icon(i, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: TextStyle(fontSize: 12, color: context.softText)),
                  const SizedBox(height: 2),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.35)),
                ]),
              ),
              if (trailing != null) trailing,
            ]),
          ),
        );

    Widget action(IconData i, String t, VoidCallback f) => Expanded(
          child: Material(
            color: Colors.white.withAlpha(22),
            shape: StadiumBorder(side: BorderSide(color: Brand.gold.withAlpha(110))),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: f,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(i, color: Brand.gold, size: 20),
                  const SizedBox(width: 8),
                  Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                ]),
              ),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ডেভেলপার সম্পর্কে'),
          Text('অ্যাপ নির্মাতার পরিচয়', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: context.softText)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 28),
        children: [
          _hero(
            context,
            top: Container(
              width: 128,
              height: 128,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.gold, width: 3), boxShadow: [BoxShadow(color: Brand.gold.withAlpha(80), blurRadius: 22)]),
              child: ClipOval(child: avatar),
            ),
            title: name.isEmpty ? 'Md. Abu Bakor Siddik' : name,
            sub: address.isEmpty ? null : address,
          ),
          const SizedBox(height: 14),
          if (email.isNotEmpty || wa.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(gradient: Brand.heroGradient, borderRadius: BorderRadius.circular(40)),
              child: Row(children: [
                if (email.isNotEmpty) action(Icons.mail_rounded, 'ইমেইল করুন', () => _open(context, 'mailto:$email')),
                if (email.isNotEmpty && wa.isNotEmpty) const SizedBox(width: 10),
                if (wa.isNotEmpty) action(Icons.chat_rounded, 'WhatsApp', () => _open(context, wa)),
              ]),
            ),
          const SizedBox(height: 16),
          if (address.isNotEmpty) info(Icons.location_on_rounded, 'ঠিকানা · Address', address),
          if (email.isNotEmpty)
            info(Icons.mail_rounded, 'ইমেইল · E-mail', email,
                onTap: () => _open(context, 'mailto:$email'),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: email));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ইমেইল কপি হয়েছে')));
                  },
                )),
          if (wa.isNotEmpty) info(Icons.chat_rounded, 'WhatsApp', wa.replaceFirst('https://wa.me/', '@'), onTap: () => _open(context, wa), trailing: const Icon(Icons.open_in_new_rounded, size: 20)),
          if (fb.isNotEmpty) info(Icons.public_rounded, 'Facebook', fb, onTap: () => _open(context, fb), trailing: const Icon(Icons.open_in_new_rounded, size: 20)),
          if (edu.isNotEmpty) ...[
            SoftCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFF1E8A63), Color(0xFF15634A)])),
                    child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('শিক্ষাগত যোগ্যতা', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                    Text('Educational Background', style: TextStyle(fontSize: 12, color: context.softText)),
                  ]),
                ]),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),
                for (var i = 0; i < edu.length; i++)
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      SizedBox(
                        width: 52,
                        child: Column(children: [
                          Container(
                            width: 50,
                            height: 50,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF1E8A63), border: Border.all(color: Brand.emerald.withAlpha(140), width: 3)),
                            child: Text(((edu[i]['level'] ?? '') as String).isEmpty ? '•' : edu[i]['level'] as String,
                                maxLines: 1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                          ),
                          if (i < edu.length - 1) Expanded(child: Container(width: 3, margin: const EdgeInsets.symmetric(vertical: 4), color: Brand.emerald.withAlpha(90))),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (((edu[i]['degree'] ?? '') as String).isNotEmpty) Text(edu[i]['degree'] as String, style: TextStyle(fontSize: 12.5, color: context.softText)),
                            Text((edu[i]['institute'] ?? '') as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.3)),
                            if (((edu[i]['period'] ?? '') as String).isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(color: Brand.gold.withAlpha(40), borderRadius: BorderRadius.circular(10)),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.event_rounded, size: 16, color: Brand.gold),
                                  const SizedBox(width: 6),
                                  Text(edu[i]['period'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                ]),
                              ),
                            ],
                          ]),
                        ),
                      ),
                    ]),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1F3A),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF3A4170)),
            ),
            child: Column(children: [
              const Icon(Icons.auto_awesome_rounded, color: Brand.gold, size: 26),
              const SizedBox(height: 8),
              Text('Developed by ${name.isEmpty ? 'Md. Abu Bakor Siddik' : name}', textAlign: TextAlign.center, style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 8),
              Container(height: 2, width: 60, color: const Color(0xFF3A4170)),
              const SizedBox(height: 8),
              Text('Copyright © ${DateTime.now().year}\nAll Rights Reserved', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFA9B0E8), fontSize: 12.5, height: 1.5)),
            ]),
          ),
        ],
      ),
    );
  }
}
