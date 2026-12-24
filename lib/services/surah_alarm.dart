import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_cache.dart';
import 'quran_service.dart';

/// একটি সুরা অ্যালার্ম: কোন সময়ে, কোন সুরা, কোন ক্বারীর তিলাওয়াতে।
class SurahAlarmItem {
  SurahAlarmItem({
    required this.id,
    required this.hour,
    required this.minute,
    required this.surah,
    required this.reciterId,
    this.reciterName = '',
    this.repeat = true,
    this.enabled = true,
    this.label = '',
    this.nextAt = 0,
  });
  int id, hour, minute, surah;
  String reciterId, reciterName, label;
  bool repeat, enabled;
  int nextAt; // পরের বাজার সময় (মিলিসেকেন্ড)

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'surah': surah,
        'rid': reciterId,
        'rname': reciterName,
        'repeat': repeat,
        'enabled': enabled,
        'label': label,
        'nextAt': nextAt,
      };

  factory SurahAlarmItem.fromJson(Map<String, dynamic> j) => SurahAlarmItem(
        id: (j['id'] as num).toInt(),
        hour: (j['hour'] as num).toInt(),
        minute: (j['minute'] as num).toInt(),
        surah: (j['surah'] as num).toInt(),
        reciterId: (j['rid'] ?? 'ar.alafasy') as String,
        reciterName: (j['rname'] ?? '') as String,
        repeat: j['repeat'] != false,
        enabled: j['enabled'] != false,
        label: (j['label'] ?? '') as String,
        nextAt: ((j['nextAt'] ?? 0) as num).toInt(),
      );
}

/// সুরা অ্যালার্ম সার্ভিস: তালিকা ফোনে রাখে, আর অ্যান্ড্রয়েডের নেটিভ অ্যালার্মে বসায়।
class SurahAlarmService extends ChangeNotifier {
  SurahAlarmService._();
  static final SurahAlarmService instance = SurahAlarmService._();
  static const _ch = MethodChannel('noor/adhan');
  static const _key = 'surahAlarms';

  List<SurahAlarmItem> items = [];
  bool loaded = false;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    items = [];
    if (raw != null) {
      try {
        items = (jsonDecode(raw) as List).map((e) => SurahAlarmItem.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {}
    }
    // একবারের অ্যালার্ম বেজে গেলে নেটিভ সেটা বন্ধ করে দেয়; তালিকাতেও বন্ধ দেখাই
    final now = DateTime.now().millisecondsSinceEpoch;
    var changed = false;
    for (final a in items) {
      if (a.enabled && !a.repeat && a.nextAt > 0 && a.nextAt < now - 60000) {
        a.enabled = false;
        changed = true;
      }
    }
    if (changed) await _persist();
    items.sort((a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute));
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  int newId() {
    var id = 1;
    while (items.any((e) => e.id == id)) {
      id++;
    }
    return id;
  }

  /// অ্যালার্ম বসায় (নতুন বা সম্পাদিত)। সফল হলে null, না হলে বাংলা ত্রুটি-বার্তা ফেরায়।
  Future<String?> save(SurahAlarmItem a) async {
    try {
      final q = QuranService.instance;
      final cache = AudioCache.instance;
      final List<String> urls;
      try {
        urls = await q.loadAudio(a.surah, a.reciterId);
      } catch (_) {
        return 'সুরার অডিওর তথ্য আনা যায়নি। একবার ইন্টারনেট চালু করে আবার চেষ্টা করুন।';
      }
      if (urls.isEmpty) return 'এই সুরার অডিও পাওয়া যায়নি।';
      String? bis;
      if (a.surah != 1 && a.surah != 9) {
        try {
          bis = (await q.loadAudio(1, a.reciterId)).first;
        } catch (_) {}
      }
      final all = [if (bis != null) bis, ...urls];
      final list = <Map<String, String>>[];
      for (final u in all) {
        list.add({'u': u, 'f': await cache.pathFor(u)});
      }
      final meta = q.surah(a.surah);
      final next = await _ch.invokeMethod('surahSet', {
        'id': a.id,
        'hour': a.hour,
        'minute': a.minute,
        'repeat': a.repeat,
        'enabled': a.enabled,
        'title': 'সূরা ${meta.bn} • তিলাওয়াতের সময়',
        'body': a.reciterName.isEmpty ? (a.label.isEmpty ? meta.ar : a.label) : a.reciterName,
        'items': list,
      });
      a.nextAt = (next as num?)?.toInt() ?? 0;
      final i = items.indexWhere((e) => e.id == a.id);
      if (i >= 0) {
        items[i] = a;
      } else {
        items.add(a);
      }
      items.sort((x, y) => (x.hour * 60 + x.minute).compareTo(y.hour * 60 + y.minute));
      await _persist();
      notifyListeners();
      // অফলাইনেও যেন বাজে, তাই পেছনে অডিও ফোনে নামিয়ে রাখা হয়
      if (a.enabled) AudioCache.instance.downloadSurah('${a.surah}_${a.reciterName}', all);
      return null;
    } on PlatformException catch (e) {
      return 'অ্যালার্ম বসানো যায়নি: ${e.message}';
    } catch (e) {
      return 'অ্যালার্ম বসানো যায়নি: $e';
    }
  }

  Future<String?> toggle(SurahAlarmItem a, bool on) {
    final c = SurahAlarmItem.fromJson(a.toJson())..enabled = on;
    return save(c);
  }

  Future<void> remove(SurahAlarmItem a) async {
    try {
      await _ch.invokeMethod('surahRemove', {'id': a.id});
    } catch (_) {}
    items.removeWhere((e) => e.id == a.id);
    await _persist();
    notifyListeners();
  }

  /// সবচেয়ে কাছের চালু অ্যালার্ম
  SurahAlarmItem? get upcoming {
    SurahAlarmItem? best;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final a in items) {
      if (!a.enabled) continue;
      var t = a.nextAt;
      if (t < now) {
        final d = DateTime.now();
        var c = DateTime(d.year, d.month, d.day, a.hour, a.minute);
        if (!c.isAfter(d)) c = c.add(const Duration(days: 1));
        t = c.millisecondsSinceEpoch;
      }
      if (best == null || t < _t(best, now)) best = a;
    }
    return best;
  }

  int _t(SurahAlarmItem a, int now) {
    if (a.nextAt >= now) return a.nextAt;
    final d = DateTime.now();
    var c = DateTime(d.year, d.month, d.day, a.hour, a.minute);
    if (!c.isAfter(d)) c = c.add(const Duration(days: 1));
    return c.millisecondsSinceEpoch;
  }

  Duration? untilNext() {
    final a = upcoming;
    if (a == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(_t(a, DateTime.now().millisecondsSinceEpoch)).difference(DateTime.now());
  }
}
