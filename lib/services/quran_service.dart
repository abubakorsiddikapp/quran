import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';

/// কুরআনের আরবি টেক্সট ও বাংলা অনুবাদ api.alquran.cloud (Tanzil এর যাচাইকৃত ডেটা) থেকে আসে
/// এবং একবার লোড হলে ফোনে ক্যাশ হয়ে অফলাইনেও চলে। টেক্সট এখানে হাতে লেখা নেই।
class QuranService {
  QuranService._();
  static final instance = QuranService._();

  static const _base = 'https://api.alquran.cloud/v1';
  static const _bismillahWords = 4;

  List<SurahMeta> surahs = [];
  List<JuzStart> juzs = [];

  /// প্রথম লোড হওয়া সূরা থেকে নেওয়া বিসমিল্লাহ (হেডারে দেখানোর জন্য)।
  String? bismillah;
  static const bismillahFallback = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  Future<void> loadMeta() async {
    if (surahs.isNotEmpty) return;
    final s = jsonDecode(await rootBundle.loadString('assets/data/surahs.json')) as List;
    surahs = s.map((e) => SurahMeta.fromJson(e as Map<String, dynamic>)).toList();
    final j = jsonDecode(await rootBundle.loadString('assets/data/juz.json')) as List;
    juzs = j.map((e) => JuzStart((e as Map)['juz'] as int, e['s'] as int, e['a'] as int)).toList();
  }

  SurahMeta surah(int n) => surahs[n - 1];

  Future<File> _file(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final d = Directory('${dir.path}/quran_cache');
    if (!await d.exists()) await d.create(recursive: true);
    return File('${d.path}/$name');
  }

  Future<bool> isCached(int s) async => (await _file('text_$s.json')).exists();

  Future<List<Ayah>> loadText(int s) async {
    final f = await _file('text_$s.json');
    String raw;
    if (await f.exists()) {
      raw = await f.readAsString();
    } else {
      final res = await http
          .get(Uri.parse('$_base/surah/$s/editions/quran-uthmani,bn.bengali'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      raw = utf8.decode(res.bodyBytes);
      final check = jsonDecode(raw);
      if (check['data'] is! List || (check['data'] as List).length < 2) {
        throw Exception('bad response');
      }
      await f.writeAsString(raw);
    }
    final data = jsonDecode(raw)['data'] as List;
    final ar = data[0]['ayahs'] as List;
    final bnList = data[1]['ayahs'] as List;
    final out = <Ayah>[];
    for (var i = 0; i < ar.length; i++) {
      var text = (ar[i]['text'] as String).trim();
      final n = ar[i]['numberInSurah'] as int;
      // এই API প্রতিটি সূরার ১ম আয়াতের আগে বিসমিল্লাহ জুড়ে দেয়; আমরা আলাদা হেডারে দেখাই।
      if (n == 1 && s != 1 && s != 9) {
        final parts = text.split(RegExp(r'\s+'));
        if (parts.length > _bismillahWords) {
          bismillah ??= parts.take(_bismillahWords).join(' ');
          text = parts.skip(_bismillahWords).join(' ');
        }
      }
      out.add(Ayah(n, text, (bnList[i]['text'] as String).trim()));
    }
    return out;
  }

  /// প্রতিটি আয়াতের অডিও URL (নির্বাচিত ক্বারী অনুযায়ী)।
  Future<List<String>> loadAudio(int s, String reciterId) async {
    final f = await _file('audio_${s}_$reciterId.json');
    String raw;
    if (await f.exists()) {
      raw = await f.readAsString();
    } else {
      final res = await http
          .get(Uri.parse('$_base/surah/$s/$reciterId'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      raw = utf8.decode(res.bodyBytes);
      await f.writeAsString(raw);
    }
    final ayahs = jsonDecode(raw)['data']['ayahs'] as List;
    return ayahs.map((a) => ((a as Map)['audio'] ?? a['audioSecondary'] ?? '') as String).toList();
  }

  /// সব সূরার টেক্সট অফলাইনের জন্য নামিয়ে রাখা।
  Future<void> downloadAll(void Function(int done) onProgress) async {
    for (var s = 1; s <= 114; s++) {
      if (!await isCached(s)) {
        await loadText(s);
      }
      onProgress(s);
    }
  }

  // ---------- শব্দার্থ (word by word) ----------
  Future<List<List<WbwWord>>> loadWords(int s, Map<String, dynamic> cfg) async {
    final f = await _file('wbw_$s.json');
    List data;
    if (await f.exists()) {
      data = jsonDecode(await f.readAsString()) as List;
    } else {
      final base = (cfg['baseUrl'] ?? 'https://api.quran.com/api/v4') as String;
      final headers = <String, String>{};
      if (((cfg['clientId'] ?? '') as String).isNotEmpty) headers['x-client-id'] = cfg['clientId'] as String;
      if (((cfg['token'] ?? '') as String).isNotEmpty) headers['x-auth-token'] = cfg['token'] as String;
      final all = <List<Map<String, String>>>[];
      var page = 1;
      while (true) {
        final uri = Uri.parse(
            '$base/verses/by_chapter/$s?language=bn&words=true&word_fields=text_uthmani&per_page=50&page=$page');
        final res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 25));
        if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
        final j = jsonDecode(utf8.decode(res.bodyBytes));
        for (final v in (j['verses'] as List)) {
          final words = <Map<String, String>>[];
          for (final w in (v['words'] as List)) {
            if (w['char_type_name'] == 'end') continue;
            words.add({
              'a': ((w['text_uthmani'] ?? w['text'] ?? '') as String),
              'm': ((w['translation']?['text'] ?? '') as String),
            });
          }
          all.add(words);
        }
        final next = j['pagination']?['next_page'];
        if (next == null) break;
        page = next as int;
      }
      data = all;
      await f.writeAsString(jsonEncode(all));
    }
    return data
        .map((v) => (v as List).map((w) => WbwWord(w['a'] as String, w['m'] as String)).toList())
        .toList();
  }
}
