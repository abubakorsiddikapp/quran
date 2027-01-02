import 'package:flutter/material.dart';
import '../services/ads.dart'; 
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prefs.dart';
import '../services/remote.dart';
import '../hub/hub_screen.dart';
import '../hub/data_amol.dart';

class _Dhikr {
  const _Dhikr(this.id, this.ar, this.bnName, this.meaning, this.target);
  final String id, ar, bnName, meaning;
  final int target;
}

/// প্রচলিত যিকিরসমূহ (আরবি পাঠ সুপরিচিত)। নিজের মতো করে লক্ষ্য বদলানো যায়।
const _dhikrs = <_Dhikr>[
  _Dhikr('subhanallah', 'سُبْحَانَ اللّٰهِ', 'সুবহানাল্লাহ', 'আল্লাহ পবিত্র', 33),
  _Dhikr('alhamdulillah', 'الْحَمْدُ لِلّٰهِ', 'আলহামদুলিল্লাহ', 'সকল প্রশংসা আল্লাহর', 33),
  _Dhikr('allahuakbar', 'اللّٰهُ أَكْبَرُ', 'আল্লাহু আকবার', 'আল্লাহ সবচেয়ে বড়', 34),
  _Dhikr('la_ilaha', 'لَا إِلٰهَ إِلَّا اللّٰهُ', 'লা ইলাহা ইল্লাল্লাহ', 'আল্লাহ ছাড়া কোনো ইলাহ নেই', 100),
  _Dhikr('istighfar', 'أَسْتَغْفِرُ اللّٰهَ', 'আস্তাগফিরুল্লাহ', 'আমি আল্লাহর কাছে ক্ষমা চাই', 100),
  _Dhikr('durood', 'اللّٰهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ', 'দরুদ', 'হে আল্লাহ, মুহাম্মাদ ﷺ-এর উপর রহমত বর্ষণ করুন', 100),
  _Dhikr('hawqala', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللّٰهِ', 'লা হাওলা ওয়ালা কুওওয়াতা', 'আল্লাহর সাহায্য ছাড়া কোনো শক্তি ও ক্ষমতা নেই', 100),
  _Dhikr('subhan_bihamdihi', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'সুবহানাল্লাহি ওয়া বিহামদিহী', 'আল্লাহ পবিত্র এবং তাঁরই প্রশংসা', 100),
  _Dhikr('subhan_azim', 'سُبْحَانَ اللَّهِ الْعَظِيمِ وَبِحَمْدِهِ', 'সুবহানাল্লাহিল আযীম ওয়া বিহামদিহী', 'মহান আল্লাহ পবিত্র এবং তাঁরই প্রশংসা', 100),
  _Dhikr('tahlil_full', 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ', 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু', 'আল্লাহ ছাড়া কোনো ইলাহ নেই, তিনি একক', 100),
  _Dhikr('kalima_tayyiba', 'لَا إِلَهَ إِلَّا اللَّهُ مُحَمَّدٌ رَسُولُ اللَّهِ', 'কালেমা তাইয়্যিবা', 'আল্লাহ ছাড়া কোনো ইলাহ নেই, মুহাম্মাদ ﷺ আল্লাহর রাসূল', 100),
  _Dhikr('hasbunallah', 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ', 'হাসবুনাল্লাহু ওয়া নি‘মাল ওয়াকীল', 'আল্লাহই আমাদের জন্য যথেষ্ট, তিনি উত্তম কর্মবিধায়ক', 100),
  _Dhikr('tawba', 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ', 'রাব্বিগফিরলী ওয়া তুব ‘আলাইয়্যা', 'হে প্রভু, আমাকে ক্ষমা করুন ও তওবা কবুল করুন', 100),
  _Dhikr('ya_hayyu', 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ', 'ইয়া হাইয়ু ইয়া কাইয়ুমু', 'হে চিরঞ্জীব, হে চিরস্থায়ী, আপনার রহমতের উসিলায় সাহায্য চাই', 100),
  _Dhikr('radhitu', 'رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا وَبِمُحَمَّدٍ نَبِيًّا', 'রাদীতু বিল্লাহি রাব্বা', 'আল্লাহকে রব, ইসলামকে দ্বীন, মুহাম্মাদ ﷺ-কে নবী হিসেবে সন্তুষ্টচিত্তে মেনে নিলাম', 3),
  _Dhikr('free', '', 'নিজের যিকির', 'যেকোনো যিকিরের জন্য মুক্ত কাউন্টার', 100),
];

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// ডিফল্ট ৭টি + ব্যবহারকারীর নিজের যোগ করা; "নিজের যিকির" মুক্ত কাউন্টার সবার শেষে
  /// এডমিন প্যানেলের "তাসবীহ তালিকা" থাকলে সেটাই (চালু থাকাগুলো); না থাকলে অ্যাপের ডিফল্ট তালিকা
  List<_Dhikr> _base() {
    final raw = context.read<RemoteHub>().config['tasbihList'];
    if (raw is! List) return _dhikrs.where((d) => d.id != 'free').toList();
    final out = <_Dhikr>[];
    for (final e in raw) {
      if (e is! Map || e['enabled'] == false) continue;
      final name = '${e['bn'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      final t = e['target'] is num ? (e['target'] as num).toInt() : int.tryParse('${e['target']}');
      out.add(_Dhikr('${e['id'] ?? name}', '${e['ar'] ?? ''}'.trim(), name, '${e['meaning'] ?? ''}'.trim(), (t ?? 33).clamp(1, 999999)));
    }
    return out;
  }

  List<_Dhikr> _all(AppSettings s) => [
        ..._base(),
        for (final c in s.customDhikrs)
          if (c.length >= 4) _Dhikr(c[0], c[2], c[1], 'আপনার নিজের যোগ করা তাসবীহ', int.tryParse(c[3]) ?? 100),
        _dhikrs.firstWhere((d) => d.id == 'free'),
      ];

  _Dhikr _cur(AppSettings s) => _all(s).firstWhere((d) => d.id == s.tasbihDhikr, orElse: () => _all(s).first);

  Future<void> _addCustom(AppSettings s) async {
    final name = TextEditingController();
    final ar = TextEditingController();
    final tg = TextEditingController(text: '33');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFFF6DC8E), Color(0xFFD9A93F)]), boxShadow: [BoxShadow(color: Brand.gold.withAlpha(80), blurRadius: 12)]),
                  child: const Icon(Icons.add_rounded, color: Color(0xFF2A1F00), size: 26),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('নিজের তাসবীহ যোগ করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
              ]),
              const SizedBox(height: 16),
              TextField(controller: name, autofocus: true, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'নাম (যেমন: ইয়া রাহমান)', prefixIcon: Icon(Icons.edit_rounded))),
              const SizedBox(height: 12),
              TextField(controller: ar, textDirection: TextDirection.rtl, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'আরবি লেখা (ঐচ্ছিক)', prefixIcon: Icon(Icons.translate_rounded))),
              const SizedBox(height: 12),
              TextField(
                controller: tg,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                decoration: const InputDecoration(labelText: 'লক্ষ্য (কতবার)', suffixText: 'বার', prefixIcon: Icon(Icons.flag_rounded)),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: const Color(0xFF2A1F00), padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.check_rounded),
                label: const Text('সংরক্ষণ করুন', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ]),
          ),
        ),
      ),
    );
    final n = name.text.trim();
    if (ok == true && n.isNotEmpty) {
      s.addCustomDhikr(n.replaceAll('\u0001', ' '), ar.text.trim().replaceAll('\u0001', ' '), (int.tryParse(tg.text.trim()) ?? 33).clamp(1, 999999));
    }
  }

  Future<void> _removeCustom(AppSettings s, _Dhikr d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('"${d.bnName}" মুছবেন?'),
        content: const Text('এই তাসবীহ ও এর গণনা মুছে যাবে।'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('মুছুন'))],
      ),
    );
    if (ok == true) s.removeCustomDhikr(d.id);
  }

  void _tap(AppSettings s, _Dhikr d) {
    final target = s.tasbihTargetOf(d.id, d.target);
    final c = s.tasbihCountOf(d.id) + 1;
    s.tasbihTick();
    s.setTasbihCountOf(d.id, c);
    _pulse.forward(from: 0);
    if (s.tasbihVibrate) {
      if (target > 0 && c % target == 0) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  void _untap(AppSettings s, _Dhikr d) {
    final c = s.tasbihCountOf(d.id);
    if (c <= 0) return;
    s.setTasbihCountOf(d.id, c - 1);
    if (s.tasbihVibrate) HapticFeedback.selectionClick();
  }

  Future<void> _customTarget(AppSettings s, _Dhikr d) async {
    final c = TextEditingController(text: '${s.tasbihTargetOf(d.id, d.target)}');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লক্ষ্য লিখুন'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          decoration: const InputDecoration(suffixText: 'বার', hintText: 'যেমন: ৫০০'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim())), child: const Text('ঠিক আছে')),
        ],
      ),
    );
    if (v != null && v > 0) s.setTasbihTargetOf(d.id, v);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    context.watch<RemoteHub>(); // এডমিনের তাসবীহ তালিকা বদলালে সাথে সাথে বদলাবে
    final d = _cur(s);
    final target = s.tasbihTargetOf(d.id, d.target);
    final count = s.tasbihCountOf(d.id);
    final inRound = target == 0 ? 0 : count % target;
    final progress = target == 0 ? 0.0 : (inRound == 0 && count > 0 ? 1.0 : inRound / target);
    final rounds = target == 0 ? 0 : count ~/ target;
    final width = MediaQuery.of(context).size.width;
    final size = (width * .78).clamp(240.0, 330.0);
    final inner = size - 44;

    return Scaffold(
      appBar: AppBar(
        title: const Text('তাসবীহ'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: GestureDetector(
              onTap: () => _addCustom(s),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Brand.gold, width: 1.3)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_circle_rounded, size: 17, color: context.accent),
                  const SizedBox(width: 4),
                  const Text('নিজের যোগ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ]),
              ),
            ),
          ),
          IconButton(
            tooltip: s.tasbihVibrate ? 'কম্পন চালু' : 'কম্পন বন্ধ',
            onPressed: () => s.tasbihVibrate = !s.tasbihVibrate,
            icon: Icon(s.tasbihVibrate ? Icons.vibration_rounded : Icons.phone_android_rounded),
          ),
          IconButton(
            tooltip: 'এই যিকির শূন্য করুন',
            onPressed: count == 0 ? null : () => s.setTasbihCountOf(d.id, 0),
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      bottomNavigationBar: const AdSlot(slot: 'tasbih_bottom', sticky: true, safeBottom: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 28),
        children: [
          // ---- আজকের পরিসংখ্যান ----
          Row(children: [
            Expanded(child: _Stat(Icons.today_rounded, 'আজ', bn(s.tasbihToday))),
            const SizedBox(width: 10),
            Expanded(child: _Stat(Icons.all_inclusive_rounded, 'মোট', bn(s.tasbihTotal))),
            const SizedBox(width: 10),
            Expanded(child: _Stat(Icons.autorenew_rounded, 'চক্র', bn(rounds))),
          ]),
          const SizedBox(height: 12),
          // ---- যিকির বাছাই ----
          SizedBox(
            height: 40,
            child: Builder(builder: (context) {
              final all = _all(s);
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: all.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final x = all[i];
                  final sel = x.id == d.id;
                  final custom = x.id.startsWith('c');
                  return GestureDetector(
                    onTap: () => s.tasbihDhikr = x.id,
                    onLongPress: custom ? () => _removeCustom(s, x) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: sel ? const LinearGradient(colors: [Color(0xFFF6DC8E), Color(0xFFD9A93F)]) : null,
                        color: sel ? null : (context.isDark ? Colors.white.withAlpha(14) : Colors.black.withAlpha(10)),
                        border: Border.all(color: Brand.gold.withAlpha(sel ? 255 : 90)),
                        boxShadow: sel ? [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 10)] : null,
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (custom) Padding(padding: const EdgeInsets.only(right: 5), child: Icon(Icons.person_rounded, size: 14, color: sel ? const Color(0xFF2A1F00) : context.accent)),
                        Text(x.bnName, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: sel ? const Color(0xFF2A1F00) : null)),
                      ]),
                    ),
                  );
                },
              );
            }),
          ),
          if (d.id.startsWith('c'))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton.icon(onPressed: () => _removeCustom(s, d), icon: const Icon(Icons.delete_outline_rounded, size: 17), label: const Text('এই তাসবীহ মুছুন'), style: TextButton.styleFrom(foregroundColor: Colors.redAccent, visualDensity: VisualDensity.compact)),
              ]),
            ),
          const SizedBox(height: 14),
          // ---- আরবি পাঠ ----
          if (d.ar.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF154236), Color(0xFF0A2820)]),
                border: Border.all(color: Brand.gold.withAlpha(110)),
              ),
              child: Column(children: [
                Text(d.ar, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: const TextStyle(color: Brand.gold, fontSize: 30, height: 1.7, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(d.meaning, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFDCE8E3), fontSize: 12.5, height: 1.4)),
              ]),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: Brand.gold.withAlpha(110))),
              child: Text(d.meaning, textAlign: TextAlign.center, style: TextStyle(color: context.softText)),
            ),
          const SizedBox(height: 20),
          // ---- প্রধান বোতাম ----
          Stack(alignment: Alignment.center, children: [
          Center(
            child: GestureDetector(
              onTap: () => _tap(s, d),
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final k = 1 - (Curves.easeOut.transform(_pulse.value < .5 ? _pulse.value * 2 : (1 - _pulse.value) * 2) * .045);
                  return Transform.scale(
                    scale: k,
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Stack(alignment: Alignment.center, children: [
                        // বাইরের উজ্জ্বল আভা
                        Container(
                          width: size - 6,
                          height: size - 6,
                          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Brand.gold.withAlpha(70), blurRadius: 34, spreadRadius: 2)]),
                        ),
                        // টিক-চিহ্নসহ প্রগ্রেস রিং
                        SizedBox(width: size, height: size, child: CustomPaint(painter: _RingPainter(progress, target))),
                        // ভেতরের গোল (গ্লাসি গ্রেডিয়েন্ট)
                        Container(
                          width: inner,
                          height: inner,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(center: Alignment(-.35, -.4), radius: 1.0, colors: [Color(0xFF2E8B72), Color(0xFF145040), Color(0xFF06241B)], stops: [0, .55, 1]),
                            border: Border.all(color: Brand.gold.withAlpha(170), width: 1.6),
                            boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 18, offset: Offset(0, 10))],
                          ),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Text(bn(count), style: TextStyle(color: Colors.white, fontSize: size * .25, fontWeight: FontWeight.w900, height: 1, shadows: const [Shadow(color: Color(0x88000000), blurRadius: 10)])),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(color: Colors.black.withAlpha(60), borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.gold.withAlpha(90))),
                              child: Text('লক্ষ্য ${bn(target)}  •  ${bn(inRound)}/${bn(target)}', style: const TextStyle(color: Brand.gold, fontWeight: FontWeight.w800, fontSize: 12.5)),
                            ),
                            const SizedBox(height: 10),
                            const Icon(Icons.touch_app_rounded, color: Color(0xFFB8CBC3), size: 22),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: Tooltip(
              message: 'ভুল হলে ১ কমান',
              child: Material(
                color: context.isDark ? const Color(0xFF1B3A30) : Colors.white,
                shape: CircleBorder(side: BorderSide(color: Brand.gold.withAlpha(200), width: 1.4)),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: count == 0 ? null : () => _untap(s, d),
                  child: SizedBox(width: 46, height: 46, child: Icon(Icons.remove_rounded, size: 26, color: count == 0 ? Colors.grey : context.accent)),
                ),
              ),
            ),
          ),
          ]),
          const SizedBox(height: 8),
          Center(child: Text('গোল বোতামের যেকোনো জায়গায় চাপ দিন', style: TextStyle(fontSize: 12, color: context.softText))),
          const SizedBox(height: 18),
          // ---- লক্ষ্য ----
          Row(children: [
            Icon(Icons.flag_rounded, size: 18, color: context.accent),
            const SizedBox(width: 6),
            const Text('লক্ষ্য ঠিক করুন', style: TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in const [33, 99, 100, 313, 1000])
              GestureDetector(
                onTap: () => s.setTasbihTargetOf(d.id, t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: target == t ? Brand.gold : (context.isDark ? Colors.white.withAlpha(14) : Colors.black.withAlpha(10)),
                    border: Border.all(color: Brand.gold.withAlpha(target == t ? 255 : 90)),
                  ),
                  child: Text(bn(t), style: TextStyle(fontWeight: FontWeight.w800, color: target == t ? const Color(0xFF2A1F00) : null)),
                ),
              ),
            GestureDetector(
              onTap: () => _customTarget(s, d),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: ![33, 99, 100, 313, 1000].contains(target) ? Brand.gold : null,
                  border: Border.all(color: Brand.gold.withAlpha(150)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.edit_rounded, size: 15, color: ![33, 99, 100, 313, 1000].contains(target) ? const Color(0xFF2A1F00) : context.accent),
                  const SizedBox(width: 5),
                  Text(![33, 99, 100, 313, 1000].contains(target) ? bn(target) : 'নিজের মতো', style: TextStyle(fontWeight: FontWeight.w800, color: ![33, 99, 100, 313, 1000].contains(target) ? const Color(0xFF2A1F00) : null)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 22),
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HubScreen(kAmolHub))),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(colors: [Color(0xFF0E3B33), Color(0xFF1B7A63)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                border: Border.all(color: Brand.gold.withAlpha(170), width: 1.2),
                boxShadow: [BoxShadow(color: Brand.gold.withAlpha(40), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFF6DC8E), Color(0xFFD9A93F)])),
                  child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF2A1F00), size: 26),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('এখানে ক্লিক করে আপনার প্রতিদিনের আমল সম্পন্ন করুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15, height: 1.35)),
                    SizedBox(height: 4),
                    Text('আমল ও যিকির ভান্ডার • সকাল-সন্ধ্যা, নামাজের পর, ঘুমের আগে—ফজিলতসহ', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: Brand.gold, size: 28),
              ]),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: context.isDark ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF154236), Color(0xFF0A2820)]) : null,
          color: context.isDark ? null : Colors.white,
          border: Border.all(color: Brand.gold.withAlpha(context.isDark ? 100 : 70)),
        ),
        child: Column(children: [
          Icon(icon, size: 17, color: Brand.gold),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          Text(label, style: TextStyle(fontSize: 11.5, color: context.softText)),
        ]),
      );
}

/// সোনালি প্রগ্রেস রিং; ৩৩/৩৪/১০০ এর মতো ছোট লক্ষ্যে পুঁতির মতো টিক-চিহ্ন দেখায়।
class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.target);
  final double progress;
  final int target;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = const Color(0x33E6BC5C);
    canvas.drawCircle(c, r, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(startAngle: -1.5708, endAngle: 4.7124, colors: [Color(0xFFF6DC8E), Color(0xFFE6BC5C), Color(0xFFD9A93F), Color(0xFFF6DC8E)]).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.5708, 6.2832 * progress, false, arc);
    if (target > 0 && target <= 100) {
      final dot = Paint()..color = const Color(0x66FFFFFF);
      final on = Paint()..color = const Color(0xFFFFFFFF);
      for (var i = 0; i < target; i++) {
        final a = -1.5708 + 6.2832 * i / target;
        final p = c + Offset.fromDirection(a, r - 13);
        canvas.drawCircle(p, target > 60 ? 1.2 : 1.8, i < (progress * target).round() ? on : dot);
      }
    }
    // শীর্ষবিন্দুতে সোনালি মুকুট-বিন্দু
    if (progress > 0 && progress < 1) {
      final a = -1.5708 + 6.2832 * progress;
      final p = c + Offset.fromDirection(a, r);
      canvas.drawCircle(p, 7, Paint()..color = const Color(0xFFFFF3C4));
      canvas.drawCircle(p, 10, Paint()..color = const Color(0x55E6BC5C));
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.progress != progress || o.target != target;
}
