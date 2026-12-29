import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/hijri_util.dart';
import '../services/prefs.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/hajj_route_map.dart';

class _Step {
  const _Step(this.id, this.title, [this.note = '']);
  final String id, title, note;
}

class _Stage {
  const _Stage(this.id, this.title, this.when, this.icon, this.steps);
  final String id, title, when;
  final IconData icon;
  final List<_Step> steps;
}

/// হজ্বের ধাপ (তামাত্তু হজ্ব — বাংলাদেশ থেকে যাওয়া অধিকাংশ হাজীর পদ্ধতি)।
/// মাসআলা-মাসায়েলে মতভেদ থাকতে পারে; নির্ভরযোগ্য আলেম ও মুআল্লিমের নির্দেশনাই চূড়ান্ত।
const _stages = <_Stage>[
  _Stage('prep', 'প্রস্তুতি', 'যাত্রার আগে', Icons.luggage_rounded, [
    _Step('p1', 'খাঁটি নিয়ত ও তওবা', 'শুধু আল্লাহর সন্তুষ্টির জন্য'),
    _Step('p2', 'হালাল অর্থ নিশ্চিত করা'),
    _Step('p3', 'ঋণ পরিশোধ, পাওনা মিটানো, ওসিয়ত লেখা'),
    _Step('p4', 'পাসপোর্ট, ভিসা, টিকা-সনদ ও টিকিট গুছিয়ে রাখা'),
    _Step('p5', 'ইহরামের কাপড়, বেল্ট/ব্যাগ ও জরুরি ওষুধ নেওয়া'),
    _Step('p6', 'হজ্বের মাসআলা শেখা (হজ্ব গাইড/আলেমের কাছে)'),
    _Step('p7', 'হোটেল, মুআল্লিম ও গ্রুপ লিডারের ঠিকানা-ফোন নম্বর সাথে রাখা'),
  ]),
  _Stage('umrah', 'ওমরাহ (তামাত্তু)', 'মক্কায় পৌঁছে', Icons.mosque_rounded, [
    _Step('u1', 'মীকাত থেকে (বা মীকাত পার হওয়ার আগে) ইহরাম ও ওমরার নিয়ত'),
    _Step('u2', 'তালবিয়া পাঠ করতে থাকা', 'কাবা দেখা পর্যন্ত'),
    _Step('u3', 'মসজিদুল হারামে প্রবেশ'),
    _Step('u4', 'তাওয়াফ — ৭ চক্কর', 'হাজরে আসওয়াদ থেকে শুরু ও শেষ'),
    _Step('u5', 'মাকামে ইবরাহীমের পেছনে/কাছে ২ রাকাত নামাজ'),
    _Step('u6', 'জমজমের পানি পান'),
    _Step('u7', 'সাফা-মারওয়া সাঈ — ৭ চক্কর', 'সাফা থেকে শুরু, মারওয়ায় শেষ'),
    _Step('u8', 'মাথা মুণ্ডন বা চুল ছোট করে ইহরাম থেকে হালাল হওয়া'),
  ]),
  _Stage('d8', '৮ জিলহজ', 'ইয়াওমুত তারউইয়া', Icons.holiday_village_rounded, [
    _Step('a1', 'ইহরাম বেঁধে হজ্বের নিয়ত (অবস্থানস্থল থেকেই)'),
    _Step('a2', 'তালবিয়া পড়তে পড়তে মিনার দিকে রওনা'),
    _Step('a3', 'মিনায় জোহর, আসর, মাগরিব, এশা ও ফজর (কসর, নিজ নিজ ওয়াক্তে)'),
  ]),
  _Stage('d9', '৯ জিলহজ', 'আরাফা — হজ্বের মূল দিন', Icons.landscape_rounded, [
    _Step('b1', 'সূর্যোদয়ের পর আরাফার ময়দানে যাওয়া'),
    _Step('b2', 'জোহর ও আসর (ইমামের সাথে/মাযহাব অনুযায়ী)'),
    _Step('b3', 'আরাফায় অবস্থান (উকূফ) — দোয়া, যিকির, ইস্তিগফার', 'সূর্যাস্ত পর্যন্ত; এটিই হজ্বের সবচেয়ে বড় রুকন'),
    _Step('b4', 'সূর্যাস্তের পর মুযদালিফার উদ্দেশে রওনা (আরাফার সীমানা ছেড়ে)'),
    _Step('b5', 'মুযদালিফায় মাগরিব ও এশা একসাথে (এশার সময়ে)'),
    _Step('b6', 'মুযদালিফায় রাত্রি যাপন ও কংকর সংগ্রহ'),
    _Step('b7', 'ফজর নামাজের পর মুযদালিফায় উকূফ (সূর্যোদয়ের আগে মিনায় রওনা)'),
  ]),
  _Stage('d10', '১০ জিলহজ', 'ঈদের দিন — ইয়াওমুন নাহর', Icons.celebration_rounded, [
    _Step('c1', 'বড় জামারায় ৭টি কংকর নিক্ষেপ'),
    _Step('c2', 'কুরবানী (হাদী)'),
    _Step('c3', 'মাথা মুণ্ডন বা চুল ছোট করা (হালাল)'),
    _Step('c4', 'তাওয়াফে ইফাযা (যিয়ারাহ) — ৭ চক্কর', 'হজ্বের ফরজ তাওয়াফ'),
    _Step('c5', 'সাফা-মারওয়া সাঈ (হজ্বের) — ৭ চক্কর', 'তামাত্তুকারীর জন্য'),
  ]),
  _Stage('d1113', '১১, ১২ (ও ১৩) জিলহজ', 'আইয়ামে তাশরীক — মিনা', Icons.add_road_rounded, [
    _Step('e1', '১১ তারিখ: মিনায় রাত্রি যাপন'),
    _Step('e2', '১১ তারিখ: সূর্য ঢলার পর ৩ জামারায় ৭টি করে কংকর (ছোট → মধ্য → বড়)'),
    _Step('e3', '১২ তারিখ: সূর্য ঢলার পর ৩ জামারায় ৭টি করে কংকর'),
    _Step('e4', '১২ তারিখ সূর্যাস্তের আগে মিনা ছাড়লে হজ্ব সম্পন্ন; নইলে ১৩ তারিখ রাত্রি যাপন ও কংকর'),
  ]),
  _Stage('wida', 'বিদায়', 'মক্কা ছাড়ার আগে', Icons.waving_hand_rounded, [
    _Step('w1', 'বিদায়ী তাওয়াফ — ৭ চক্কর', 'মক্কা ছাড়ার আগে শেষ কাজ'),
    _Step('w2', 'জমজমের পানি পান ও শেষ দোয়া'),
    _Step('w3', 'ঐচ্ছিক: মদীনায় মসজিদে নববী যিয়ারত', 'এটি হজ্বের অংশ নয়, তবে সুন্নত যিয়ারত হিসেবে অনেকে করেন'),
  ]),
];

class HajjScreen extends StatefulWidget {
  const HajjScreen({super.key});
  @override
  State<HajjScreen> createState() => _HajjScreenState();
}

class _HajjScreenState extends State<HajjScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  SharedPreferences? _p;
  final Set<String> _done = {};
  int _tawaf = 0, _sai = 0;

  static final _total = _stages.fold<int>(0, (a, s) => a + s.steps.length);

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _p = p;
        _done.addAll(p.getStringList('hajjDone') ?? const []);
        _tawaf = p.getInt('hajjTawaf') ?? 0;
        _sai = p.getInt('hajjSai') ?? 0;
      });
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() => _done.contains(id) ? _done.remove(id) : _done.add(id));
    _p?.setStringList('hajjDone', _done.toList());
    HapticFeedback.selectionClick();
  }

  void _setTawaf(int v) {
    setState(() => _tawaf = v.clamp(0, 7));
    _p?.setInt('hajjTawaf', _tawaf);
    HapticFeedback.lightImpact();
  }

  void _setSai(int v) {
    setState(() => _sai = v.clamp(0, 7));
    _p?.setInt('hajjSai', _sai);
    HapticFeedback.lightImpact();
  }

  /// আগামী ৮ জিলহজ (হজ্ব শুরু) পর্যন্ত কত দিন বাকি; হজ্বের দিনগুলোতে "আজ ... জিলহজ"
  String _countdown() {
    final today = DateTime.now();
    final off = context.read<AppSettings>().hijriOffset;
    final h = hijriOf(today, off);
    if (h.hMonth == 12 && h.hDay >= 8 && h.hDay <= 13) {
      return 'আজ ${bn(h.hDay)} জিলহজ — হজ্বের দিন';
    }
    var y = h.hYear;
    if (h.hMonth == 12 && h.hDay > 13) y++;
    if (h.hMonth > 12) y++;
    try {
      final g = hijriToGregorian(y, 12, 8, off);
      if (g == null) return '';
      final days = DateTime(g.year, g.month, g.day).difference(DateTime(today.year, today.month, today.day)).inDays;
      if (days < 0) return '';
      return 'হজ্ব শুরু (৮ জিলহজ, ${bn(y)} হিজরি) — আনুমানিক ${bn(days)} দিন বাকি';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = _total == 0 ? 0.0 : _done.length / _total;
    final cd = _countdown();
    return Scaffold(
      appBar: AppBar(
        title: const Text('হজ্ব ট্র্যাকার'),
        actions: [
          IconButton(
            tooltip: 'সব রিসেট',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('সব মুছে নতুন করে শুরু?'),
                  content: const Text('চেকলিস্টের সব টিক ও কাউন্টার শূন্য হয়ে যাবে।'),
                  actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('হ্যাঁ, রিসেট'))],
                ),
              );
              if (ok == true) {
                setState(() {
                  _done.clear();
                  _tawaf = 0;
                  _sai = 0;
                });
                _p?.setStringList('hajjDone', []);
                _p?.setInt('hajjTawaf', 0);
                _p?.setInt('hajjSai', 0);
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          dividerColor: Colors.transparent,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800),
          tabs: const [Tab(text: 'চেকলিস্ট'), Tab(text: 'কাউন্টার'), Tab(text: 'তালবিয়া ও তথ্য')],
        ),
      ),
      bottomNavigationBar: const AdSlot(slot: 'hajj_bottom', sticky: true, safeBottom: true),
      body: TabBarView(controller: _tab, children: [_checklist(context, pct, cd), _counters(context), _info(context)]),
    );
  }

  Widget _checklist(BuildContext context, double pct, String cd) {
    final dark = context.isDark;
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B5E4D), Color(0xFF0B2A21)]),
            border: Border.all(color: Brand.gold.withAlpha(120)),
          ),
          child: Row(children: [
            SizedBox(
              width: 74,
              height: 74,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(width: 74, height: 74, child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: pct), duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic, builder: (context, v, _) => CircularProgressIndicator(value: v, strokeWidth: 7, color: Brand.gold, backgroundColor: Colors.white.withAlpha(30)))),
                Text('${bn((pct * 100).round())}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('আপনার হজ্ব যাত্রা', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('${bn(_done.length)}/${bn(_total)} ধাপ সম্পন্ন', style: const TextStyle(color: Color(0xFFDCE8E3), fontSize: 13)),
                if (cd.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(cd, style: const TextStyle(color: Brand.gold, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35)),
                ],
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text('🗺️  যাত্রাপথের মানচিত্র', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.accent)),
            ),
            const HajjRouteMap(),
          ]),
        ),
        const SizedBox(height: 12),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text('🧭  দিন অনুযায়ী যাত্রা-নির্দেশনা', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.accent)),
            ),
            const HajjTimeline(),
          ]),
        ),
        const SizedBox(height: 6),
        for (final st in _stages) ...[
          Builder(builder: (context) {
            final dn = st.steps.where((e) => _done.contains(e.id)).length;
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
              child: Row(children: [
                IconBadge(st.icon, size: 40, gold: dn == st.steps.length),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(st.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    Text(st.when, style: TextStyle(fontSize: 12, color: context.softText)),
                  ]),
                ),
                Text('${bn(dn)}/${bn(st.steps.length)}', style: TextStyle(fontWeight: FontWeight.w800, color: dn == st.steps.length ? Brand.gold : context.softText)),
              ]),
            );
          }),
          for (final s in st.steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SoftCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                onTap: () => _toggle(s.id),
                child: Row(children: [
                  Checkbox(value: _done.contains(s.id), onChanged: (_) => _toggle(s.id), activeColor: Brand.gold, checkColor: const Color(0xFF2A1F00)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.title,
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.35, decoration: _done.contains(s.id) ? TextDecoration.lineThrough : null, color: _done.contains(s.id) ? context.softText : null)),
                        if (s.note.isNotEmpty) Text(s.note, style: TextStyle(fontSize: 11.5, color: context.softText, height: 1.35)),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Brand.gold.withAlpha(dark ? 28 : 40), border: Border.all(color: Brand.gold.withAlpha(90))),
          child: Text('এই তালিকা সাধারণ গাইড হিসেবে (তামাত্তু হজ্ব)। কিরান বা ইফরাদ হজ্ব এবং মাযহাবভেদে কিছু বিষয়ে পার্থক্য আছে — আপনার মুআল্লিম বা নির্ভরযোগ্য আলেমের নির্দেশনা অনুসরণ করুন।',
              style: TextStyle(fontSize: 12, height: 1.5, color: context.softText)),
        ),
      ],
    );
  }

  Widget _ring(BuildContext context, String title, String sub, int v, void Function(int) set, IconData icon) {
    final full = v >= 7;
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          IconBadge(icon, size: 40, gold: full),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            Text(sub, style: TextStyle(fontSize: 12, color: context.softText)),
          ])),
        ]),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () => set(v + 1),
          child: SizedBox(
            width: 170,
            height: 170,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(width: 170, height: 170, child: CircularProgressIndicator(value: v / 7, strokeWidth: 9, color: Brand.gold, backgroundColor: Brand.gold.withAlpha(36))),
              Container(
                width: 138,
                height: 138,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1F6B57), Color(0xFF0B2A21)])),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(bn(v), style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w900, height: 1)),
                  Text(full ? 'সম্পন্ন ✓' : '/ ${bn(7)} চক্কর', style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          OutlinedButton.icon(onPressed: v > 0 ? () => set(v - 1) : null, icon: const Icon(Icons.remove_rounded), label: const Text('একটি কম')),
          const SizedBox(width: 10),
          TextButton.icon(onPressed: v > 0 ? () => set(0) : null, icon: const Icon(Icons.refresh_rounded), label: const Text('শূন্য')),
        ]),
        const SizedBox(height: 4),
        Text('গোল বোতামে চাপ দিলে এক চক্কর বাড়বে', style: TextStyle(fontSize: 11.5, color: context.softText)),
      ]),
    );
  }

  Widget _counters(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 30),
        children: [
          _ring(context, 'তাওয়াফ কাউন্টার', 'কাবা ঘরের চারপাশে ৭ চক্কর', _tawaf, _setTawaf, Icons.sync_rounded),
          const SizedBox(height: 12),
          _ring(context, 'সাঈ কাউন্টার', 'সাফা ↔ মারওয়া ৭ চক্কর (সাফা থেকে শুরু, মারওয়ায় শেষ)', _sai, _setSai, Icons.swap_horiz_rounded),
        ],
      );

  Widget _info(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 30),
        children: [
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('তালবিয়া', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.accent)),
              const SizedBox(height: 12),
              const Text(
                'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 24, height: 2, fontWeight: FontWeight.w600),
              ),
              const Divider(height: 24),
              Text('অর্থ: আমি হাজির, হে আল্লাহ, আমি হাজির। আমি হাজির, আপনার কোনো শরীক নেই, আমি হাজির। নিশ্চয়ই সকল প্রশংসা ও নিয়ামত আপনারই এবং রাজত্বও; আপনার কোনো শরীক নেই।',
                  style: TextStyle(fontSize: 13.5, height: 1.6, color: context.softText)),
            ]),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('হজ্বের তারিখ (হিজরি)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.accent)),
              const SizedBox(height: 10),
              for (final r in const [
                ['৮ জিলহজ', 'মিনায় গমন (ইয়াওমুত তারউইয়া)'],
                ['৯ জিলহজ', 'আরাফার ময়দান, রাতে মুযদালিফা'],
                ['১০ জিলহজ', 'জামারা, কুরবানী, মাথা মুণ্ডন, তাওয়াফে ইফাযা'],
                ['১১–১২ (১৩)', 'মিনায় অবস্থান ও তিন জামারায় কংকর'],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(width: 92, child: Text(r[0], style: const TextStyle(fontWeight: FontWeight.w800))),
                    Expanded(child: Text(r[1], style: TextStyle(color: context.softText, height: 1.35))),
                  ]),
                ),
              Text('চাঁদ দেখার উপর নির্ভর করায় সৌদি আরবের ঘোষণা অনুযায়ী তারিখ এক দিন এদিক-ওদিক হতে পারে।', style: TextStyle(fontSize: 12, color: context.softText, height: 1.4)),
            ]),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ইহরামের সময় যা নিষিদ্ধ (সংক্ষেপে)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: context.accent)),
              const SizedBox(height: 10),
              for (final t in const [
                'পুরুষের জন্য সেলাই করা কাপড় ও মাথা ঢাকা',
                'নখ-চুল কাটা, সুগন্ধি ব্যবহার',
                'স্বামী-স্ত্রীর মেলামেশা ও বিয়ের প্রস্তাব/আলোচনা',
                'ঝগড়া-বিবাদ, গুনাহের কাজ',
                'স্থলের শিকার করা বা শিকারে সাহায্য করা, গাছ-ঘাস কাটা',
              ])
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('• ', style: TextStyle(color: context.accent, fontWeight: FontWeight.w900)),
                  Expanded(child: Text(t, style: TextStyle(color: context.softText, height: 1.4))),
                ])),
              const SizedBox(height: 4),
              Text('বিস্তারিত বিধান ও কাফফারার জন্য আলেমের কাছ থেকে জেনে নিন।', style: TextStyle(fontSize: 12, color: context.softText)),
            ]),
          ),
        ],
      );
}
