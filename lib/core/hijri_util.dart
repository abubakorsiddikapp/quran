import 'package:hijri/hijri_calendar.dart';
import 'bn.dart';

HijriCalendar hijriOf(DateTime d, int offsetDays) =>
    HijriCalendar.fromDate(d.add(Duration(days: offsetDays)));

/// "৭ রজব ১৪৪৮"
String hijriString(DateTime d, int offsetDays) {
  final h = hijriOf(d, offsetDays);
  return '${bn(h.hDay)} ${hijriMonthsBn[h.hMonth - 1]} ${bn(h.hYear)}';
}

/// হিজরি তারিখ → ইংরেজি তারিখ (অফসেট বিবেচনা করে)
DateTime? hijriToGregorian(int y, int m, int d, int offsetDays) {
  try {
    final g = HijriCalendar().hijriToGregorian(y, m, d);
    return DateTime(g.year, g.month, g.day).subtract(Duration(days: offsetDays));
  } catch (_) {
    return null;
  }
}
