import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class _Q {
  const _Q(this.cat, this.q, this.o, this.exp);
  final String cat, q, exp;

  /// প্রথম বিকল্পটিই সঠিক উত্তর (দেখানোর সময় এলোমেলো করা হয়)
  final List<String> o;
}

const List<_Q> _bank = [
  _Q('কুরআন', 'কুরআনে মোট কতটি সূরা আছে?', ['১১৪টি', '১১০টি', '১২০টি', '১০০টি'], 'কুরআনে ১১৪টি সূরা আছে।'),
  _Q('কুরআন', 'কুরআনের প্রথম নাযিল হওয়া আয়াতগুলো কোন সূরার?', ['সূরা আলাক', 'সূরা ফাতিহা', 'সূরা বাকারা', 'সূরা ইখলাস'], 'হেরা গুহায় সূরা আলাকের প্রথম আয়াতগুলো প্রথম নাযিল হয়।'),
  _Q('কুরআন', 'কুরআনের সবচেয়ে বড় সূরা কোনটি?', ['সূরা বাকারা', 'সূরা ইয়াসীন', 'সূরা আলে ইমরান', 'সূরা নিসা'], 'সূরা আল-বাকারা সবচেয়ে বড় সূরা।'),
  _Q('কুরআন', 'কুরআনের সবচেয়ে ছোট সূরা কোনটি?', ['সূরা কাওসার', 'সূরা ইখলাস', 'সূরা নাস', 'সূরা ফালাক'], 'সূরা আল-কাওসারে ৩টি আয়াত আছে।'),
  _Q('কুরআন', 'সূরা ফাতিহায় কয়টি আয়াত?', ['৭টি', '৫টি', '৯টি', '১০টি'], 'সূরা ফাতিহায় ৭টি আয়াত।'),
  _Q('কুরআন', 'কুরআন কয়টি পারায় বিভক্ত?', ['৩০টি', '২৪টি', '২৯টি', '৪০টি'], 'কুরআন ৩০ পারায় বিভক্ত।'),
  _Q('কুরআন', 'কোন সূরার শুরুতে “বিসমিল্লাহ” নেই?', ['সূরা তাওবা', 'সূরা ফাতিহা', 'সূরা আনআম', 'সূরা কাহফ'], 'সূরা আত-তাওবার শুরুতে বিসমিল্লাহ নেই।'),
  _Q('কুরআন', 'কোন সূরায় “বিসমিল্লাহ” দুইবার এসেছে?', ['সূরা নামল', 'সূরা বাকারা', 'সূরা ইয়াসীন', 'সূরা মারইয়াম'], 'সূরা নামলে শুরুতে এবং ৩০ নং আয়াতে (সুলাইমান আ.-এর চিঠিতে) এসেছে।'),
  _Q('নবী-রাসূল', 'প্রথম নবী কে ছিলেন?', ['আদম (আ.)', 'নূহ (আ.)', 'ইবরাহীম (আ.)', 'ইদরীস (আ.)'], 'আদম (আ.) প্রথম মানুষ ও প্রথম নবী।'),
  _Q('নবী-রাসূল', '“খলিলুল্লাহ” (আল্লাহর বন্ধু) উপাধি কোন নবীর?', ['ইবরাহীম (আ.)', 'মূসা (আ.)', 'ঈসা (আ.)', 'ইউসুফ (আ.)'], 'ইবরাহীম (আ.) খলিলুল্লাহ।'),
  _Q('নবী-রাসূল', '“কালিমুল্লাহ” (আল্লাহর সঙ্গে কথোপকথনকারী) উপাধি কার?', ['মূসা (আ.)', 'ঈসা (আ.)', 'দাউদ (আ.)', 'ইয়াহইয়া (আ.)'], 'মূসা (আ.) কালিমুল্লাহ।'),
  _Q('নবী-রাসূল', 'কোন নবীকে মাছ গিলে ফেলেছিল?', ['ইউনুস (আ.)', 'আইয়ুব (আ.)', 'ইদরীস (আ.)', 'হূদ (আ.)'], 'ইউনুস (আ.)-এর ঘটনা কুরআনে এসেছে।'),
  _Q('নবী-রাসূল', 'কোন নবীর ওপর তাওরাত নাযিল হয়?', ['মূসা (আ.)', 'দাউদ (আ.)', 'ঈসা (আ.)', 'ইবরাহীম (আ.)'], 'তাওরাত মূসা (আ.)-এর ওপর নাযিল হয়।'),
  _Q('নবী-রাসূল', 'কোন নবীর ওপর যাবুর নাযিল হয়?', ['দাউদ (আ.)', 'মূসা (আ.)', 'ঈসা (আ.)', 'সুলাইমান (আ.)'], 'যাবুর দাউদ (আ.)-এর ওপর নাযিল হয়।'),
  _Q('নবী-রাসূল', 'কোন নবীর ওপর ইঞ্জিল নাযিল হয়?', ['ঈসা (আ.)', 'মূসা (আ.)', 'ইয়াহইয়া (আ.)', 'যাকারিয়া (আ.)'], 'ইঞ্জিল ঈসা (আ.)-এর ওপর নাযিল হয়।'),
  _Q('নবী-রাসূল', 'শেষ নবী কে?', ['মুহাম্মদ ﷺ', 'ঈসা (আ.)', 'মূসা (আ.)', 'ইবরাহীম (আ.)'], 'মুহাম্মদ ﷺ শেষ নবী ও রাসূল।'),
  _Q('সীরাত', 'নবীজি ﷺ কোথায় জন্মগ্রহণ করেন?', ['মক্কা', 'মদিনা', 'তায়েফ', 'জেদ্দা'], 'নবীজি ﷺ মক্কায় জন্মগ্রহণ করেন।'),
  _Q('সীরাত', 'নবীজি ﷺ-এর মায়ের নাম কী?', ['আমিনা', 'হালিমা', 'খাদিজা', 'ফাতিমা'], 'মায়ের নাম আমিনা বিনতে ওয়াহাব।'),
  _Q('সীরাত', 'নবীজি ﷺ-এর প্রথম স্ত্রী কে?', ['খাদিজা (রা.)', 'আয়িশা (রা.)', 'হাফসা (রা.)', 'সাওদা (রা.)'], 'খাদিজা (রা.) প্রথম স্ত্রী ও প্রথম ঈমান আনয়নকারী।'),
  _Q('সীরাত', 'প্রথম ওহী কোথায় নাযিল হয়?', ['হেরা গুহা', 'সাওর গুহা', 'কাবা ঘর', 'মসজিদে নববী'], 'হেরা গুহায় প্রথম ওহী নাযিল হয়।'),
  _Q('সীরাত', 'নবীজি ﷺ মক্কা থেকে কোথায় হিজরত করেন?', ['মদিনা', 'তায়েফ', 'হাবশা', 'ইয়েমেন'], 'মদিনায় হিজরত করেন (৬২২ খ্রি.)।'),
  _Q('সীরাত', 'বদরের যুদ্ধ কত হিজরিতে হয়?', ['২য় হিজরি', '১ম হিজরি', '৫ম হিজরি', '৮ম হিজরি'], 'বদরের যুদ্ধ ২য় হিজরির রমজানে হয়।'),
  _Q('সীরাত', 'মক্কা বিজয় কত হিজরিতে হয়?', ['৮ম হিজরি', '৬ষ্ঠ হিজরি', '১০ম হিজরি', '৫ম হিজরি'], 'মক্কা বিজয় ৮ম হিজরিতে।'),
  _Q('সীরাত', 'নবীজি ﷺ কত বছর বয়সে ওফাত করেন?', ['৬৩ বছর', '৬০ বছর', '৭০ বছর', '৫৫ বছর'], 'প্রসিদ্ধ মতে ৬৩ বছর বয়সে ওফাত।'),
  _Q('ইবাদত', 'ইসলামের রুকন কয়টি?', ['৫টি', '৪টি', '৬টি', '৭টি'], 'শাহাদাত, নামাজ, যাকাত, রোজা ও হজ — ৫টি।'),
  _Q('ইবাদত', 'প্রতিদিন কত ওয়াক্ত নামাজ ফরজ?', ['৫ ওয়াক্ত', '৪ ওয়াক্ত', '৬ ওয়াক্ত', '৩ ওয়াক্ত'], 'পাঁচ ওয়াক্ত নামাজ ফরজ।'),
  _Q('ইবাদত', 'যাকাতের সাধারণ হার কত?', ['২.৫%', '৫%', '১০%', '২০%'], 'নেসাব পূর্ণ সম্পদের ২.৫% যাকাত।'),
  _Q('ইবাদত', 'ফজরের ফরজ নামাজ কত রাকাত?', ['২ রাকাত', '৩ রাকাত', '৪ রাকাত', '১ রাকাত'], 'ফজরের ফরজ ২ রাকাত।'),
  _Q('ইবাদত', 'মাগরিবের ফরজ নামাজ কত রাকাত?', ['৩ রাকাত', '২ রাকাত', '৪ রাকাত', '৫ রাকাত'], 'মাগরিবের ফরজ ৩ রাকাত।'),
  _Q('ইবাদত', 'রোজা কোন মাসে ফরজ?', ['রমজান', 'শাবান', 'শাওয়াল', 'মুহাররম'], 'রমজান মাসের রোজা ফরজ।'),
  _Q('ইবাদত', 'হজ কোন মাসে হয়?', ['জিলহজ', 'রমজান', 'মুহাররম', 'রজব'], 'হজ জিলহজ মাসে হয়।'),
  _Q('ইবাদত', 'ঈমানের রুকন কয়টি?', ['৬টি', '৫টি', '৪টি', '৭টি'], 'আল্লাহ, ফেরেশতা, কিতাব, রাসূল, আখিরাত ও তাকদীর — ৬টি।'),
  _Q('সাহাবি', 'প্রথম খলিফা কে?', ['আবু বকর (রা.)', 'উমর (রা.)', 'উসমান (রা.)', 'আলী (রা.)'], 'আবু বকর সিদ্দীক (রা.) প্রথম খলিফা।'),
  _Q('সাহাবি', 'দ্বিতীয় খলিফা কে?', ['উমর (রা.)', 'আবু বকর (রা.)', 'আলী (রা.)', 'উসমান (রা.)'], 'উমর ইবনুল খাত্তাব (রা.) দ্বিতীয় খলিফা।'),
  _Q('সাহাবি', 'তৃতীয় খলিফা কে?', ['উসমান (রা.)', 'আলী (রা.)', 'উমর (রা.)', 'তালহা (রা.)'], 'উসমান ইবনে আফফান (রা.) তৃতীয় খলিফা।'),
  _Q('সাহাবি', 'চতুর্থ খলিফা কে?', ['আলী (রা.)', 'উসমান (রা.)', 'যুবাইর (রা.)', 'সাদ (রা.)'], 'আলী ইবনে আবী তালিব (রা.) চতুর্থ খলিফা।'),
  _Q('সাহাবি', 'প্রথম মুয়াজ্জিন কে ছিলেন?', ['বিলাল (রা.)', 'আনাস (রা.)', 'সালমান (রা.)', 'খালিদ (রা.)'], 'বিলাল ইবনে রাবাহ (রা.) প্রথম মুয়াজ্জিন।'),
  _Q('সাহাবি', '“ফারুক” উপাধি কার?', ['উমর (রা.)', 'আবু বকর (রা.)', 'আলী (রা.)', 'হামযা (রা.)'], 'উমর (রা.) আল-ফারুক।'),
  _Q('সাধারণ', 'মুসলিমদের কিবলা কী?', ['কাবা শরীফ', 'মসজিদে নববী', 'মসজিদুল আকসা', 'হেরা গুহা'], 'কাবা শরীফের দিকে ফিরে নামাজ পড়া হয়।'),
  _Q('সাধারণ', 'হিজরি সন কোন মাস দিয়ে শুরু হয়?', ['মুহাররম', 'রমজান', 'রজব', 'রবিউল আউয়াল'], 'হিজরি বর্ষের প্রথম মাস মুহাররম।'),
  _Q('সাধারণ', 'মসজিদে নববী কোথায়?', ['মদিনা', 'মক্কা', 'জেরুজালেম', 'তায়েফ'], 'মসজিদে নববী মদিনায়।'),
  _Q('সাধারণ', 'ঈদুল ফিতর কোন মাসে?', ['শাওয়াল', 'রমজান', 'জিলহজ', 'শাবান'], 'শাওয়াল মাসের ১ তারিখ ঈদুল ফিতর।'),
  _Q('সাধারণ', 'সপ্তাহের কোন দিন জুমার নামাজ?', ['শুক্রবার', 'বৃহস্পতিবার', 'শনিবার', 'রবিবার'], 'জুমার নামাজ শুক্রবার।'),
];

const _cats = ['সব বিষয় মিলিয়ে', 'কুরআন', 'নবী-রাসূল', 'সীরাত', 'ইবাদত', 'সাহাবি', 'সাধারণ'];

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  String _cat = _cats.first;
  List<_Q> _qs = [];
  List<List<String>> _opts = [];
  int _i = 0, _score = 0, _best = 0;
  int? _picked;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  String get _key => 'quizBest_$_cat';

  Future<void> _loadBest() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (mounted) setState(() => _best = p.getInt(_key) ?? 0);
    } catch (_) {}
  }

  void _start() {
    final r = Random();
    final pool = _bank.where((q) => _cat == _cats.first || q.cat == _cat).toList()..shuffle(r);
    _qs = pool.take(10).toList();
    _opts = [
      for (final q in _qs) (List<String>.of(q.o)..shuffle(r)),
    ];
    setState(() {
      _i = 0;
      _score = 0;
      _picked = null;
      _running = true;
    });
  }

  Future<void> _finish() async {
    if (_score > _best) {
      try {
        final p = await SharedPreferences.getInstance();
        await p.setInt(_key, _score);
      } catch (_) {}
      _best = _score;
    }
    setState(() => _running = false);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('কুইজ শেষ'),
        content: Text('আপনার স্কোর: ${bn(_score)}/${bn(_qs.length)}\nসর্বোচ্চ স্কোর: ${bn(_best)}'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('ঠিক আছে'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ইসলামিক কুইজ')),
      body: _running ? _quiz(context) : _home(context),
    );
  }

  Widget _home(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      SoftCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('বিষয় বেছে নিন', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: context.accent)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in _cats)
              ChoiceChip(
                label: Text(c),
                selected: _cat == c,
                onSelected: (_) {
                  setState(() => _cat = c);
                  _loadBest();
                },
              ),
          ]),
          const SizedBox(height: 14),
          Text('সর্বোচ্চ স্কোর: ${bn(_best)}', style: TextStyle(color: context.softText)),
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: _start, icon: const Icon(Icons.play_arrow_rounded), label: const Text('কুইজ শুরু করুন')),
        ]),
      ),
      const SizedBox(height: 10),
      Text('প্রতি রাউন্ডে ১০টি প্রশ্ন, প্রতিটির উত্তরের ব্যাখ্যা দেখানো হবে। প্রশ্নগুলো সহজ ও সুপরিচিত তথ্যের ওপর ভিত্তি করে লেখা।', style: TextStyle(fontSize: 12.5, color: context.softText, height: 1.5)),
    ]);
  }

  Widget _quiz(BuildContext context) {
    final q = _qs[_i];
    final opts = _opts[_i];
    final answered = _picked != null;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      LinearProgressIndicator(value: (_i + 1) / _qs.length, minHeight: 6, borderRadius: BorderRadius.circular(6)),
      const SizedBox(height: 8),
      Text('প্রশ্ন ${bn(_i + 1)}/${bn(_qs.length)} • ${q.cat} • স্কোর ${bn(_score)}', style: TextStyle(fontSize: 12.5, color: context.softText)),
      const SizedBox(height: 12),
      SoftCard(padding: const EdgeInsets.all(16), child: Text(q.q, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.5))),
      const SizedBox(height: 10),
      for (var k = 0; k < opts.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _optTile(context, opts[k], k, q.o.first == opts[k], answered),
        ),
      if (answered) ...[
        SoftCard(padding: const EdgeInsets.all(14), child: Text(q.exp, style: const TextStyle(height: 1.5))),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            if (_i + 1 >= _qs.length) {
              _finish();
            } else {
              setState(() {
                _i++;
                _picked = null;
              });
            }
          },
          child: Text(_i + 1 >= _qs.length ? 'ফলাফল দেখুন' : 'পরের প্রশ্ন'),
        ),
      ],
    ]);
  }

  Widget _optTile(BuildContext context, String text, int k, bool correct, bool answered) {
    Color? bg;
    IconData? ic;
    if (answered) {
      if (correct) {
        bg = const Color(0xFF2E9E6B).withOpacity(0.18);
        ic = Icons.check_circle_rounded;
      } else if (_picked == k) {
        bg = const Color(0xFFE5604A).withOpacity(0.18);
        ic = Icons.cancel_rounded;
      }
    }
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: answered
          ? null
          : () => setState(() {
                _picked = k;
                if (correct) _score++;
              }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: bg ?? context.cardColor, border: Border.all(color: Brand.hairline)),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))),
          if (ic != null) Icon(ic, color: correct ? const Color(0xFF2E9E6B) : const Color(0xFFE5604A)),
        ]),
      ),
    );
  }
}
