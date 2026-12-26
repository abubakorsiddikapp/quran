/// ইসলামিক শিক্ষা হাব — ডেটা-চালিত স্ক্রিনের মডেল।
/// এক জায়গায় সব বিষয়ের (নামাজ, অজু, দোয়া, সুন্নাহ...) কনটেন্ট একই প্রিমিয়াম ডিজাইনে দেখানো হয়।

/// একটি কনটেন্ট আইটেম (ধাপ / কার্ড / প্রশ্ন / চেক / কাউন্টার / গ্রিড-ঘর)।
class HI {
  const HI(
    this.id,
    this.title, {
    this.tag = '',
    this.sub = '',
    this.pts = const [],
    this.ar = '',
    this.tr = '',
    this.mn = '',
    this.fz = '',
    this.src = '',
    this.grade = '',
    this.warn = '',
    this.q,
    this.n = 0,
  });

  /// স্থায়ী আইডি (মুখস্থ/প্রিয়/গণনা সংরক্ষণে লাগে) — কখনো বদলাবেন না।
  final String id;
  final String title;

  /// ছোট ট্যাগ (যেমন: ফরজ, সুন্নত, সহীহ)
  final String tag;
  final String sub;

  /// বুলেট পয়েন্ট
  final List<String> pts;

  /// আরবি, বাংলা উচ্চারণ, অর্থ
  final String ar, tr, mn;

  /// ফজিলত / শিক্ষা-নোট
  final String fz;

  /// সূত্র (যেমন: সহীহ বুখারী) ও মান (সহীহ/হাসান)
  final String src, grade;

  /// সতর্কবার্তা
  final String warn;

  /// কুরআনের আয়াত-রেফারেন্স: [সূরা, আয়াত] অথবা [সূরা, শুরু, শেষ]।
  /// আরবি ও অনুবাদ অ্যাপের ভেতরের যাচাইকৃত কুরআন-ডেটা থেকে দেখানো হয় (হাতে লেখা নয়)।
  final List<int>? q;

  /// কাউন্টারের লক্ষ্য (যেমন ৩৩)
  final int n;
}

/// একটি সেকশন। kind: steps | cards | qa | checks | counters | grid | facts | notes
class HS {
  const HS(
    this.kind,
    this.items, {
    this.title = '',
    this.sub = '',
    this.daily = false,
    this.memo = false,
    this.cols = 4,
  });
  final String kind;
  final List<HI> items;
  final String title, sub;

  /// প্রতিদিন নতুন করে শুরু হবে (চেকলিস্ট ও কাউন্টার)
  final bool daily;

  /// কার্ডে "মুখস্থ হয়েছে?" চেক দেখাবে
  final bool memo;

  /// গ্রিডের কলাম সংখ্যা
  final int cols;
}

class HT {
  const HT(this.label, this.secs);
  final String label;
  final List<HS> secs;
}

class HubDef {
  const HubDef({
    required this.id,
    required this.title,
    required this.sub,
    required this.arTitle,
    this.heroLabel = '',
    this.heroAr = '',
    this.heroMn = '',
    this.heroRef = '',
    this.stats = const [],
    this.note = '',
    required this.tabs,
  });
  final String id, title, sub, arTitle;
  final String heroLabel, heroAr, heroMn, heroRef;

  /// [সংখ্যা, লেবেল]
  final List<List<String>> stats;
  final String note;
  final List<HT> tabs;
}
