import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart' show ArabicFonts;

/// ব্যবহারকারীর সেটিংস, বুকমার্ক ও সর্বশেষ পঠিত — ফোনেই সংরক্ষিত।
class AppSettings extends ChangeNotifier {
  AppSettings._(this._p) {
    ArabicFonts.current = _p.getString('arabicFont') ?? 'amiri';
  }
  final SharedPreferences _p;

  static Future<AppSettings> load() async =>
      AppSettings._(await SharedPreferences.getInstance());

  void _done() => notifyListeners();

  // ---- থিম ----
  ThemeMode get themeMode => ThemeMode.values[_p.getInt('theme') ?? 2];
  set themeMode(ThemeMode m) {
    _p.setInt('theme', m.index);
    _done();
  }

  // ---- কুরআন ----
  /// আরবি লেখার ফন্ট (পুরো অ্যাপে — কুরআন, দোয়া, আসমাউল হুসনা সব জায়গায়)
  String get arabicFont => _p.getString('arabicFont') ?? 'amiri';
  set arabicFont(String v) {
    _p.setString('arabicFont', v);
    ArabicFonts.current = v;
    _done();
  }

  double get arabicSize => _p.getDouble('arabicSize') ?? 44;
  set arabicSize(double v) {
    _p.setDouble('arabicSize', v.clamp(22.0, 52.0).toDouble());
    _done();
  }

  /// পাঠের ধরন: ayah (আয়াত হাইলাইট) | word (শব্দ হাইলাইট) | page (আলাদা পাঠের পাতা)
  String get readMode => _p.getString('readMode') ?? 'ayah';
  set readMode(String v) {
    _p.setString('readMode', v);
    notifyListeners();
  }

  bool get showTranslation => _p.getBool('showTr') ?? true;
  set showTranslation(bool v) {
    _p.setBool('showTr', v);
    _done();
  }

  /// ওয়াক্ত হলে আজানের শব্দ বাজবে 
  bool get adhanSound => _p.getBool('adhanSound') ?? true;
  set adhanSound(bool v) {
    _p.setBool('adhanSound', v);
    _done();
  }

  /// প্রতিটি ওয়াক্তের আজান ওয়াক্ত শুরুর কত মিনিট আগে/পরে বাজবে।
  /// ডিফল্ট: জোহর ৩০ মিনিট পরে, বাকিগুলো ঠিক ওয়াক্তের সময়ে (০)।
  int adhanOffset(String key) => _p.getInt('adhanOff_$key') ?? (key == 'dhuhr' ? (_p.getInt('dhuhrDelay') ?? 30) : 0);
  void setAdhanOffset(String key, int v) {
    _p.setInt('adhanOff_$key', v.clamp(-30, 90));
    _done();
  }

  bool get showWords => _p.getBool('showWords') ?? true;
  set showWords(bool v) {
    _p.setBool('showWords', v);
    _done();
  }

  /// 'taisirul' (Quran.com 161) | 'muhiuddin' (Tanzil)
  String get trSource => _p.getString('trSource') ?? 'taisirul';
  set trSource(String v) {
    _p.setString('trSource', v);
    _done();
  }

  bool get showTranslit => _p.getBool('showTl') ?? true;
  set showTranslit(bool v) {
    _p.setBool('showTl', v);
    _done();
  }

  String get reciter => _p.getString('reciter') ?? 'ar.alafasy';
  set reciter(String v) {
    _p.setString('reciter', v);
    _done();
  }

  int get lastSurah => _p.getInt('lastSurah') ?? 0;
  int get lastAyah => _p.getInt('lastAyah') ?? 0;
  /// পড়ার সময় স্ক্রল করে থাকা জায়গা মনে রাখে — দৈনিক লক্ষ্যে কিছু যোগ করে না (লক্ষ্য শুধু শোনা আয়াত গোনে)।
  void setLastRead(int surah, int ayah) {
    _p.setInt('lastSurah', surah);
    _p.setInt('lastAyah', ayah);
    _done();
  }

  /// অডিওতে একটি আয়াত শোনা হলে: সর্বশেষ পঠিত ঠিক হয় ও আজকের গণনায় ঠিক ১টি যোগ হয়।
  void recordListen(int surah, int ayah) {
    _countRead(1);
    _p.setInt('lastSurah', surah);
    _p.setInt('lastAyah', ayah);
    _done();
  }

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) {
    _p.setBool('onboarded', v);
    _done();
  }

  // ---- আজকের আয়াত নোটিফিকেশন ----
  bool get dailyAyahOn => _p.getBool('dailyAyahOn') ?? false;
  set dailyAyahOn(bool v) {
    _p.setBool('dailyAyahOn', v);
    _done();
  }

  /// মধ্যরাত থেকে মিনিট (ডিফল্ট সকাল ৮:০০)
  int get dailyAyahMin => _p.getInt('dailyAyahMin') ?? 480;
  set dailyAyahMin(int v) {
    _p.setInt('dailyAyahMin', v);
    _done();
  }

  // ---- দৈনিক তিলাওয়াত লক্ষ্য ও ধারাবাহিকতা (শুধু ফোনে থাকে) ----
  static String _dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int get dailyGoal => _p.getInt('dailyGoal') ?? 100;
  set dailyGoal(int v) {
    _p.setInt('dailyGoal', v);
    _done();
  }

  int get todayAyahs => _p.getString('todayKey') == _dayKey(DateTime.now()) ? (_p.getInt('todayCount') ?? 0) : 0;

  List<String> get _readDays => _p.getStringList('readDays') ?? [];

  void _countRead(int n) {
    final k = _dayKey(DateTime.now());
    final base = todayAyahs;
    _p.setString('todayKey', k);
    _p.setInt('todayCount', base + n);
    final days = _readDays;
    if (!days.contains(k)) {
      days.add(k);
      _p.setStringList('readDays', days.length > 400 ? days.sublist(days.length - 400) : days);
    }
  }

  /// টানা কত দিন তিলাওয়াত হয়েছে (আজ বা গতকাল থেকে পেছনে গুনে)
  int get streak {
    final days = _readDays.toSet();
    var d = DateTime.now();
    if (!days.contains(_dayKey(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(_dayKey(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  Set<String> get bookmarks => (_p.getStringList('bookmarks') ?? []).toSet();
  bool isBookmarked(int s, int a) => bookmarks.contains('$s:$a');
  void toggleBookmark(int s, int a) {
    final set = bookmarks;
    final k = '$s:$a';
    if (!set.remove(k)) set.add(k);
    _p.setStringList('bookmarks', set.toList());
    _done();
  }

  // ---- হিজরি ও নামাজ ----
  /// এডমিন প্যানেল থেকে সবার জন্য ঘোষিত হিজরি সংশোধন (থাকলে এটাই প্রযোজ্য)
  Map<String, int>? adminHijriMap;
  void setAdminHijriMap(Map<String, int>? m) {
    adminHijriMap = m;
    _done();
  }

  /// ব্যবহারকারীর দেশের কোড (লোকেশন থেকে; না থাকলে BD)
  String get countryCode => _p.getString('cc') ?? 'BD';
  void saveCountry(String cc) {
    if (cc.isEmpty || cc == countryCode) return;
    _p.setString('cc', cc.toUpperCase());
    _done();
  }

  int? get adminHijri => adminHijriMap?[countryCode];

  int get userHijriOffset => _p.getInt('hijriOffset') ?? -1;
  int get hijriOffset => adminHijri ?? userHijriOffset;
  set hijriOffset(int v) {
    _p.setInt('hijriOffset', v.clamp(-3, 3).toInt());
    _done();
  }

  bool get asrHanafi => _p.getBool('asrHanafi') ?? true;
  set asrHanafi(bool v) {
    _p.setBool('asrHanafi', v);
    _done();
  }

  bool notifyFor(String prayerKey) => _p.getBool('n_$prayerKey') ?? true;
  void setNotifyFor(String prayerKey, bool v) {
    _p.setBool('n_$prayerKey', v);
    _done();
  }

  bool prayed(DateTime day, String key) =>
      (_p.getStringList('prayed_${_dk(day)}') ?? []).contains(key);
  void togglePrayed(DateTime day, String key) {
    final k = 'prayed_${_dk(day)}';
    final l = (_p.getStringList(k) ?? []).toList();
    if (!l.remove(key)) l.add(key);
    _p.setStringList(k, l);
    _done();
  }

  String _dk(DateTime d) => '${d.year}${d.month}${d.day}';

  // ---- লোকেশন ----
  bool get autoLocation => _p.getBool('autoLoc') ?? true;
  set autoLocation(bool v) {
    _p.setBool('autoLoc', v);
    _done();
  }

  double? get savedLat => _p.getDouble('lat');
  double? get savedLng => _p.getDouble('lng');
  String get savedPlace => _p.getString('place') ?? '';
  void saveLocation(double lat, double lng, String place) {
    _p.setDouble('lat', lat);
    _p.setDouble('lng', lng);
    _p.setString('place', place);
    _done();
  }

  // ---- তাসবীহ ----
  int get tasbihCount => _p.getInt('tasbih') ?? 0;
  set tasbihCount(int v) {
    _p.setInt('tasbih', v);
    _done();
  }

  int get tasbihTarget => _p.getInt('tasbihTarget') ?? 33;
  set tasbihTarget(int v) {
    _p.setInt('tasbihTarget', v);
    _done();
  }

  // তাসবীহ: নির্বাচিত যিকির, প্রতিটির আলাদা গণনা, আজকের ও মোট গণনা, কম্পন
  String get tasbihDhikr => _p.getString('tasbihDhikr') ?? 'subhanallah';
  set tasbihDhikr(String v) {
    _p.setString('tasbihDhikr', v);
    _done();
  }

  /// ব্যবহারকারীর নিজের যোগ করা তাসবীহ: প্রতিটি "id|নাম|আরবি|লক্ষ্য" আকারে
  List<List<String>> get customDhikrs => [for (final e in (_p.getStringList('customDhikr') ?? const <String>[])) e.split('\u0001')];
  void addCustomDhikr(String name, String arabic, int target) {
    final list = _p.getStringList('customDhikr') ?? <String>[];
    final id = 'c${DateTime.now().millisecondsSinceEpoch}';
    list.add([id, name, arabic, '$target'].join('\u0001'));
    _p.setStringList('customDhikr', list);
    _p.setString('tasbihDhikr', id);
    _done();
  }

  void removeCustomDhikr(String id) {
    final list = (_p.getStringList('customDhikr') ?? <String>[]).where((e) => !e.startsWith('$id\u0001')).toList();
    _p.setStringList('customDhikr', list);
    _p.remove('tc_$id');
    _p.remove('tt_$id');
    if (tasbihDhikr == id) _p.setString('tasbihDhikr', 'subhanallah');
    _done();
  }

  bool get tasbihVibrate => _p.getBool('tasbihVib') ?? true;
  set tasbihVibrate(bool v) {
    _p.setBool('tasbihVib', v);
    _done();
  }

  int get tasbihTotal => _p.getInt('tasbihTotal') ?? 0;
  int get tasbihToday => _p.getString('tasbihDay') == _dayKey(DateTime.now()) ? (_p.getInt('tasbihTodayN') ?? 0) : 0;

  /// প্রতি চাপে একবার ডাকুন: আজকের ও মোট গণনা বাড়ায়
  void tasbihTick() {
    final k = _dayKey(DateTime.now());
    final cur = tasbihToday;
    _p.setString('tasbihDay', k);
    _p.setInt('tasbihTodayN', cur + 1);
    _p.setInt('tasbihTotal', tasbihTotal + 1);
  }

  /// প্রতিটি যিকিরের নিজস্ব গণনা ও লক্ষ্য (যিকির বদলালে আগেরটার গণনা হারায় না)
  int tasbihCountOf(String id) => _p.getInt('tc_$id') ?? 0;
  void setTasbihCountOf(String id, int v) {
    _p.setInt('tc_$id', v);
    _done();
  }

  int tasbihTargetOf(String id, int def) => _p.getInt('tt_$id') ?? def;
  void setTasbihTargetOf(String id, int v) {
    _p.setInt('tt_$id', v);
    _done();
  }

  // ---- নোটিশ ----
  int get lastSeenNotice => _p.getInt('seenNotice') ?? 0;
  set lastSeenNotice(int v) {
    _p.setInt('seenNotice', v);
    _done();
  }
}
