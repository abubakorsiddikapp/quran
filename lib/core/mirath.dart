/// মীরাস (উত্তরাধিকার) হিসাবের নিয়ম — হানাফি মাযহাব অনুযায়ী প্রচলিত মূল নিয়ম।
/// সীমা: নাতি-নাতনি, দাদা-দাদি, নানি, বৈমাত্রেয়/বৈপিত্রেয় ভাইবোন, চাচা প্রমুখ ধরা হয়নি।
int _gcd(int a, int b) => b == 0 ? a.abs() : _gcd(b, a % b);

class Fr {
  final int n, d;
  const Fr._(this.n, this.d);
  factory Fr(int n, int d) {
    if (n == 0) return const Fr._(0, 1);
    final g = _gcd(n, d);
    return Fr._(n ~/ g, d ~/ g);
  }
  static const zero = Fr._(0, 1);
  static const one = Fr._(1, 1);
  Fr operator +(Fr o) => Fr(n * o.d + o.n * d, d * o.d);
  Fr operator -(Fr o) => Fr(n * o.d - o.n * d, d * o.d);
  Fr operator *(Fr o) => Fr(n * o.n, d * o.d);
  Fr operator /(Fr o) => Fr(n * o.d, d * o.n);
  bool get isZero => n == 0;
  double get v => n / d;
  bool operator >(Fr o) => n * o.d > o.n * d;
  bool operator <(Fr o) => n * o.d < o.n * d;
  @override
  String toString() => d == 1 ? '$n' : '$n/$d';
}

class MirathInput {
  MirathInput({this.male = true, this.husband = false, this.wives = 0, this.sons = 0, this.daughters = 0, this.father = false, this.mother = false, this.brothers = 0, this.sisters = 0});
  bool male; // মৃত ব্যক্তি পুরুষ?
  bool husband;
  int wives, sons, daughters, brothers, sisters;
  bool father, mother;
}

class Share {
  Share(this.key, this.label, this.count, this.total, this.note);
  final String key, label, note;
  final int count;
  final Fr total; // এই দলের মোট অংশ
}

class MirathResult {
  MirathResult(this.shares, this.notes, this.leftover);
  final List<Share> shares;
  final List<String> notes;
  final Fr leftover; // কেউ না পেলে বাকি অংশ
}

MirathResult calcMirath(MirathInput x) {
  final notes = <String>[];
  final hasSpouse = x.male ? x.wives > 0 : x.husband;
  final children = x.sons + x.daughters;
  final sibCount = x.brothers + x.sisters;
  final blockedSib = x.sons > 0 || x.father;
  if (blockedSib && sibCount > 0) {
    notes.add(x.sons > 0 ? 'পুত্র থাকায় ভাই-বোন পাবে না।' : 'পিতা থাকায় ভাই-বোন পাবে না।');
  }
  final fixed = <String, Fr>{};
  final labels = <String, String>{};
  final counts = <String, int>{};
  final nt = <String, String>{};
  void put(String k, String l, int c, Fr f, String note) {
    fixed[k] = f;
    labels[k] = l;
    counts[k] = c;
    nt[k] = note;
  }

  Fr spouseShare = Fr.zero;
  if (x.male && x.wives > 0) {
    spouseShare = children > 0 ? Fr(1, 8) : Fr(1, 4);
    put('wife', 'স্ত্রী', x.wives, spouseShare, children > 0 ? 'সন্তান থাকায় ১/৮' : 'সন্তান না থাকায় ১/৪');
  }
  if (!x.male && x.husband) {
    spouseShare = children > 0 ? Fr(1, 4) : Fr(1, 2);
    put('husband', 'স্বামী', 1, spouseShare, children > 0 ? 'সন্তান থাকায় ১/৪' : 'সন্তান না থাকায় ১/২');
  }
  if (x.mother) {
    if (children > 0 || sibCount >= 2) {
      put('mother', 'মাতা', 1, Fr(1, 6), children > 0 ? 'সন্তান থাকায় ১/৬' : 'দুই বা বেশি ভাই-বোন থাকায় ১/৬');
    } else if (x.father && hasSpouse) {
      put('mother', 'মাতা', 1, (Fr.one - spouseShare) / Fr(3, 1), 'স্বামী/স্ত্রীর অংশ দেওয়ার পর বাকির ১/৩');
    } else {
      put('mother', 'মাতা', 1, Fr(1, 3), 'সন্তান/একাধিক ভাই-বোন না থাকায় ১/৩');
    }
  }
  if (x.father && x.sons > 0) {
    put('father', 'পিতা', 1, Fr(1, 6), 'পুত্র থাকায় ১/৬');
  } else if (x.father && x.daughters > 0) {
    put('father', 'পিতা', 1, Fr(1, 6), 'কন্যা থাকায় ১/৬ এবং অবশিষ্ট (আসাবা)');
  }
  // কন্যা (পুত্র না থাকলে নির্দিষ্ট অংশ)
  if (x.sons == 0 && x.daughters > 0) {
    put('daughter', 'কন্যা', x.daughters, x.daughters == 1 ? Fr(1, 2) : Fr(2, 3), x.daughters == 1 ? 'একমাত্র কন্যা ১/২' : 'দুই বা বেশি কন্যা মিলে ২/৩');
  }
  // বোন (পুত্র/পিতা নেই, ভাই নেই, কন্যা নেই)
  if (!blockedSib && x.brothers == 0 && x.sisters > 0 && x.daughters == 0) {
    put('sister', 'সহোদরা বোন', x.sisters, x.sisters == 1 ? Fr(1, 2) : Fr(2, 3), x.sisters == 1 ? 'একমাত্র বোন ১/২' : 'দুই বা বেশি বোন মিলে ২/৩');
  }

  var sum = Fr.zero;
  for (final f in fixed.values) {
    sum = sum + f;
  }

  // অবশিষ্ট ভোগী (আসাবা) দল ও ওজন
  final asaba = <String, int>{}; // key → মোট ওজন
  final asabaCount = <String, int>{};
  if (x.sons > 0) {
    asaba['son'] = 2 * x.sons;
    asabaCount['son'] = x.sons;
    if (x.daughters > 0) {
      asaba['daughter'] = x.daughters;
      asabaCount['daughter'] = x.daughters;
    }
  } else if (x.father) {
    asaba['father'] = 1;
    asabaCount['father'] = 1;
  } else if (!blockedSib) {
    if (x.brothers > 0) {
      asaba['brother'] = 2 * x.brothers;
      asabaCount['brother'] = x.brothers;
      if (x.sisters > 0) {
        asaba['sister'] = x.sisters;
        asabaCount['sister'] = x.sisters;
      }
    } else if (x.sisters > 0 && x.daughters > 0) {
      asaba['sister'] = 1;
      asabaCount['sister'] = x.sisters;
      notes.add('কন্যার সাথে বোন অবশিষ্ট অংশের (আসাবা) হকদার।');
    }
  }

  final out = <String, Fr>{};
  var leftover = Fr.zero;
  if (sum > Fr.one) {
    notes.add('অংশের যোগফল ১-এর বেশি হওয়ায় ‘আউল’ প্রয়োগ হয়েছে — সবার অংশ আনুপাতিক হারে কমেছে।');
    fixed.forEach((k, f) => out[k] = f / sum);
  } else {
    fixed.forEach((k, f) => out[k] = f);
    final rest = Fr.one - sum;
    if (!rest.isZero) {
      if (asaba.isNotEmpty) {
        var w = 0;
        asaba.forEach((_, v) => w += v);
        asaba.forEach((k, v) => out[k] = (out[k] ?? Fr.zero) + rest * Fr(v, w));
      } else {
        // রাদ্দ: স্বামী/স্ত্রী বাদে অন্যদের মধ্যে আনুপাতিক হারে
        var nonSp = Fr.zero;
        fixed.forEach((k, f) {
          if (k != 'wife' && k != 'husband') nonSp = nonSp + f;
        });
        if (nonSp.isZero) {
          leftover = rest;
          notes.add('অন্য কোনো নিকটাত্মীয় না থাকায় বাকি অংশ এই হিসাবে বণ্টন করা যায়নি — আলেমের পরামর্শ নিন।');
        } else {
          notes.add('অবশিষ্ট অংশ থাকায় ‘রাদ্দ’ প্রয়োগ হয়েছে — স্বামী/স্ত্রী বাদে অন্য অংশীদারদের আনুপাতিক হারে ফেরত গেছে।');
          final room = Fr.one - (out['wife'] ?? Fr.zero) - (out['husband'] ?? Fr.zero);
          for (final k in fixed.keys.toList()) {
            if (k == 'wife' || k == 'husband') continue;
            out[k] = fixed[k]! / nonSp * room;
          }
        }
      }
    }
  }

  const order = ['husband', 'wife', 'father', 'mother', 'son', 'daughter', 'brother', 'sister'];
  const names = {'son': 'পুত্র', 'daughter': 'কন্যা', 'father': 'পিতা', 'brother': 'সহোদর ভাই', 'sister': 'সহোদরা বোন'};
  final res = <Share>[];
  for (final k in order) {
    final t = out[k];
    if (t == null || t.isZero) continue;
    final c = counts[k] ?? asabaCount[k] ?? 1;
    final label = labels[k] ?? names[k] ?? k;
    var note = nt[k] ?? 'অবশিষ্ট অংশ (আসাবা)';
    if (asaba.containsKey(k) && nt[k] != null) note = '${nt[k]}';
    res.add(Share(k, label, c, t, note));
  }
  return MirathResult(res, notes, leftover);
}
