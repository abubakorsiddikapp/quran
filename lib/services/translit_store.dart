import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// বাংলা উচ্চারণ: অ্যাপের সাইজ কম রাখতে অ্যাপের ভেতরে নেই — প্রথমবার নামিয়ে ফোনে রাখা হয়,
/// এরপর ইন্টারনেট ছাড়াই চলে। মাঝে মাঝে (৩ দিনে একবার) নতুন সংস্করণ আছে কিনা দেখে নেয়।
class TranslitStore extends ChangeNotifier {
  TranslitStore._();
  static final TranslitStore instance = TranslitStore._();

  static const url = 'https://abubakorsiddikapp.github.io/quran/data/translit.json';

  Map<int, List<String>>? _data;
  bool _loadedLocal = false;
  bool _busy = false;

  bool get ready => _data != null;

  Future<File> _file() async {
    final base = await getApplicationDocumentsDirectory();
    return File('${base.path}/translit_v1.json');
  }

  Map<int, List<String>>? _parse(String raw) {
    final j = jsonDecode(raw) as Map;
    final s = j['s'] as Map;
    final m = <int, List<String>>{};
    s.forEach((k, v) => m[int.parse(k as String)] = [for (final e in (v as List)) e as String]);
    return m.length == 114 ? m : null;
  }

  /// ফোনে জমা ফাইল থেকে লোড (নেট লাগে না)
  Future<bool> loadLocal() async {
    if (_data != null) return true;
    if (_loadedLocal) return false;
    _loadedLocal = true;
    try {
      final f = await _file();
      if (await f.exists()) {
        final m = _parse(await f.readAsString());
        if (m != null) {
          _data = m;
          notifyListeners();
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  /// ইন্টারনেট থেকে নামিয়ে ফোনে রাখা। সফল হলে true।
  Future<bool> download() async {
    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 40));
      if (res.statusCode != 200) return false;
      final raw = utf8.decode(res.bodyBytes);
      final m = _parse(raw);
      if (m == null) return false;
      final f = await _file();
      await f.writeAsString(raw, flush: true);
      _data = m;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// রিডারের জন্য: ফোনে থাকলে সেটা, না থাকলে একবার নামানোর চেষ্টা। কখনো এরর ছোঁড়ে না।
  Future<void> ensure() async {
    if (_data != null || _busy) return;
    _busy = true;
    try {
      if (!await loadLocal()) await download();
    } finally {
      _busy = false;
    }
  }

  /// ফোনে থাকা ফাইল ৩ দিনের বেশি পুরনো হলে পেছনে নতুনটা এনে নেওয়া
  Future<void> refreshIfOld() async {
    try {
      final f = await _file();
      if (!await f.exists()) return;
      final age = DateTime.now().difference(await f.lastModified());
      if (age.inDays >= 3) await download();
    } catch (_) {}
  }

  List<String>? forSurah(int surah, int ayahCount) {
    final l = _data?[surah];
    if (l == null || l.length != ayahCount) return null;
    return l;
  }
}
