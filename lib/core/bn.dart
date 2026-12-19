/// বাংলা সংখ্যা, তারিখ ও সময়ের সাহায্যকারী ফাংশন।
const _digits = '০১২৩৪৫৬৭৮৯';

String bn(Object n) => n.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => _digits[int.parse(m[0]!)],
    );

const bnWeekdays = [
  'সোমবার',
  'মঙ্গলবার',
  'বুধবার',
  'বৃহস্পতিবার',
  'শুক্রবার',
  'শনিবার',
  'রবিবার',
];

const bnMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

const hijriMonthsBn = [
  'মুহাররম',
  'সফর',
  'রবিউল আউয়াল',
  'রবিউস সানি',
  'জমাদিউল আউয়াল',
  'জমাদিউস সানি',
  'রজব',
  "শা'বান",
  'রমজান',
  'শাওয়াল',
  'জিলকদ',
  'জিলহজ',
];

String bnDate(DateTime d) =>
    '${bnWeekdays[d.weekday - 1]}, ${bn(d.day)} ${bnMonths[d.month - 1]} ${bn(d.year)}';

/// "০৫:১৮" ধরনের সময়
String bnClock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${bn(h.toString().padLeft(2, '0'))}:${bn(t.minute.toString().padLeft(2, '0'))}';
}

String ampm(DateTime t) => t.hour >= 12 ? 'PM' : 'AM';

String bnTime(DateTime t) => '${bnClock(t)} ${ampm(t)}';

String bnDuration(Duration d) {
  if (d.isNegative) d = Duration.zero;
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h > 0) return '${bn(h)} ঘণ্টা ${bn(m)} মিনিট';
  return '${bn(m)} মিনিট';
}

String bnCountdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int v) => bn(v.toString().padLeft(2, '0'));
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}
