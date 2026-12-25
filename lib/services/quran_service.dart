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
  static const qcRecitations = {
    'ar.abdulbasitmurattal': 2,
    'ar.abdurrahmaansudais': 3,
    'ar.shaatree': 4,
    'ar.hanirifai': 5,
    'ar.husary': 6,
    'ar.alafasy': 7,
    'ar.minshawi': 9,
    'ar.saoodshuraym': 10,
  };
  final Map<String, QcAudio?> _qc = {};

  /// Quran.com অডিও + শব্দ-সময় (থাকলে); একবার চেষ্টা হয়, না পেলে null।
  Future<QcAudio?> qcFor(int s, String reciterId) async {
    final id = qcRecitations[reciterId];
    if (id == null) return null;
    final k = '$s-$reciterId';
    if (_qc.containsKey(k)) return _qc[k];
    QcAudio? r;
    try {
      r = await loadQcAudio(s, id, surah(s).ayahs);
    } catch (_) {
      r = null;
    }
    _qc[k] = r;
    return r;
  }

  Future<List<String>> loadAudio(int s, String reciterId) async {
    final qc = await qcFor(s, reciterId);
    if (qc != null) return qc.urls;
    return _loadAudioFallback(s, reciterId);
  }

  Future<List<String>> _loadAudioFallback(int s, String reciterId) async {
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
  Future<bool> downloadAll(void Function(int done) onProgress, {bool Function()? cancelled}) async {
    for (var s = 1; s <= 114; s++) {
      if (cancelled?.call() == true) return false;
      if (!await isCached(s)) {
        await loadText(s);
      }
      onProgress(s);
    }
    return true;
  }

  // ---------- অনুবাদ নির্বাচন: Quran.com থেকে (যেমন তাইসিরুল কুরআন = রিসোর্স 161) ----------
  Future<List<String>> loadTranslationById(int s, int id, int ayahCount, String base) async {
    final f = await _file('tr_${id}_$s.json');
    List<String> out;
    if (await f.exists()) {
      out = (jsonDecode(await f.readAsString()) as List).map((e) => '$e').toList();
    } else {
      out = [];
      var page = 1;
      while (true) {
        final uri = Uri.parse('$base/verses/by_chapter/$s?translations=$id&fields=verse_key&per_page=50&page=$page');
        final res = await http.get(uri).timeout(const Duration(seconds: 25));
        if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
        final j = jsonDecode(utf8.decode(res.bodyBytes));
        for (final v in (j['verses'] as List)) {
          final tr = (v['translations'] as List?) ?? const [];
          out.add(tr.isEmpty ? '' : _cleanHtml('${tr.first['text'] ?? ''}'));
        }
        if (j['pagination']?['next_page'] == null) break;
        page++;
      }
      if (out.length == ayahCount && out.every((e) => e.trim().isNotEmpty)) {
        await f.writeAsString(jsonEncode(out));
      }
    }
    if (out.length != ayahCount) throw Exception('mismatch');
    return out;
  }

  String _cleanHtml(String s) => s
      .replaceAll(RegExp(r'<sup[^>]*>.*?</sup>', dotAll: true), '')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .trim();

  // ---------- বাংলা উচ্চারণ (অ্যাডমিন প্যানেলের URL থেকে; আমরা নিজে তৈরি করি না) ----------
  /// urlTemplate এ {n} = সূরা নম্বর। ফেরত তালিকার দৈর্ঘ্য আয়াত-সংখ্যার সমান না হলে ভুল মিলে যাওয়া এড়াতে বাতিল।
  Future<List<String>> loadTranslit(int s, int ayahCount, Map<String, dynamic> cfg) async {
    final tpl = ((cfg['urlTemplate'] ?? '') as String).trim();
    if (tpl.isEmpty) throw Exception('no url');
    if (!tpl.contains('{n}')) return _translitFromWhole(s, ayahCount, tpl);
    final f = await _file('tl_${s}_${tpl.hashCode}.json');
    dynamic data;
    if (await f.exists()) {
      data = jsonDecode(await f.readAsString());
    } else {
      final res = await _getWithFallback(tpl.replaceAll('{n}', '$s'));
      data = jsonDecode(utf8.decode(res.bodyBytes));
    }
    final out = _extractTexts(data);
    if (out.length != ayahCount) throw Exception('mismatch');
    if (!await f.exists()) await f.writeAsString(jsonEncode(data));
    return out;
  }

  /// লিংক 404 হলে বিকল্প রূপ চেষ্টা: সংস্করণ-ট্যাগ (@1) বাদ দিয়ে, তারপর .min বাদ দিয়ে।
  /// অন্য সার্ভিসের জন্য: ক্যাশসহ JSON আনা।
  /// Quran.com-এর আয়াত-ভিত্তিক তিলাওয়াত: প্রতি আয়াতের অডিও লিংক + শব্দ-সময় ([শব্দ নং (১ থেকে), শুরু ms, শেষ ms])।
  /// একই ফাইলের সময় ব্যবহার হয় বলে হাইলাইট নির্ভুল মেলে। না পেলে null (তখন আগের অডিও ও আন্দাজি সময়)।
  Future<QcAudio?> loadQcAudio(int surah, int recitationId, int ayahCount) async {
    final d = await fetchJsonCached('qc2_${recitationId}_$surah.json',
        'https://api.quran.com/api/v4/verses/by_chapter/$surah?audio=$recitationId&per_page=300&fields=verse_key');
    final urls = <int, String>{};
    final segs = <int, List<List<int>>>{};
    void take(String? vk, dynamic a) {
      if (a is! Map || vk == null) return;
      final parts = vk.split(':');
      final n = parts.length == 2 ? int.tryParse(parts[1]) : null;
      if (n == null) return;
      var u = '${a['url'] ?? ''}';
      if (u.isEmpty) return;
      if (u.startsWith('//')) {
        u = 'https:$u';
      } else if (!u.startsWith('http')) {
        u = 'https://verses.quran.com/${u.replaceFirst(RegExp(r'^/+'), '')}';
      }
      urls[n] = u;
      final raw = a['segments'];
      if (raw is List) {
        final list = <List<int>>[];
        for (final e in raw) {
          if (e is! List || e.length < 3) continue;
          final w = (e[0] as num?)?.toInt() ?? 0;
          final st = (e[1] as num?)?.toInt() ?? -1;
          final en = (e[2] as num?)?.toInt() ?? -1;
          if (w >= 1 && st >= 0 && en > st) list.add([w, st, en]);
        }
        if (list.isNotEmpty) segs[n] = list;
      }
    }

    if (d is Map) {
      for (final v in (d['verses'] as List? ?? const [])) {
        if (v is Map) take('${v['verse_key'] ?? ''}', v['audio']);
      }
      for (final f in (d['audio_files'] as List? ?? const [])) {
        if (f is Map) take('${f['verse_key'] ?? ''}', f);
      }
    }
    if (urls.length != ayahCount || segs.length < ayahCount * 0.9) return null;
    return QcAudio([for (var n = 1; n <= ayahCount; n++) urls[n] ?? ''], segs);
  }

  Future<dynamic> fetchJsonCached(String cacheName, String url) async {
    final f = await _file(cacheName);
    if (await f.exists()) return jsonDecode(await f.readAsString());
    final res = await _getWithFallback(url);
    final body = utf8.decode(res.bodyBytes);
    final data = jsonDecode(body);
    await f.writeAsString(body);
    return data;
  }

  Future<http.Response> _getWithFallback(String url) async {
    final tries = <String>{url, url.replaceFirst(RegExp(r'@[^/]+/'), '/'), url.replaceFirst('.min.json', '.json'),
      url.replaceFirst(RegExp(r'@[^/]+/'), '/').replaceFirst('.min.json', '.json')}.toList();
    // jsDelivr বড় রিপো (৫০MB+) দেয় না — তাই GitHub raw দিয়েও চেষ্টা
    final m = RegExp(r'cdn\.jsdelivr\.net/gh/([^/]+)/([^/@]+)(?:@([^/]+))?/(.+)$').firstMatch(url);
    if (m != null) {
      for (final br in [if (m[3] != null) m[3]!, 'main', 'master']) {
        final raw = 'https://raw.githubusercontent.com/${m[1]}/${m[2]}/$br/${m[4]}';
        tries.add(raw);
        tries.add(raw.replaceFirst('.min.json', '.json'));
      }
    }
    Object? last;
    for (final u in tries) {
      try {
        final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 60));
        if (res.statusCode == 200) return res;
        last = 'HTTP ${res.statusCode}';
      } catch (e) {
        last = e;
      }
    }
    throw Exception('$last');
  }

  Map<String, List<String>>? _tlWhole;

  /// পুরো কুরআনের একটি ফাইল (URL এ {n} নেই): [{chapter, verse, text}] ধরনের তালিকা থেকে সূরা অনুযায়ী ভাগ করে ক্যাশ করা হয়।
  Future<List<String>> _translitFromWhole(int s, int ayahCount, String url) async {
    if (_tlWhole == null) {
      final f = await _file('tl_all_${url.hashCode}.json');
      Map<String, List<String>> m;
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map;
        m = j.map((k, v) => MapEntry(k as String, (v as List).map((e) => '$e').toList()));
      } else {
        final res = await _getWithFallback(url);
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        dynamic list = data;
        if (data is Map) {
          list = data['quran'] ?? data['verses'] ?? data['data'] ?? data.values.firstWhere((v) => v is List, orElse: () => []);
        }
        m = {};
        if (list is List) {
          for (final e in list) {
            if (e is! Map) continue;
            final c = e['chapter'] ?? e['surah'] ?? e['sura'];
            final v = e['text'] ?? e['transliteration'] ?? '';
            if (c == null) continue;
            m.putIfAbsent('$c', () => []).add(v is String ? v : '');
          }
        }
        if (m.isEmpty) throw Exception('format');
        await f.writeAsString(jsonEncode(m));
      }
      _tlWhole = m;
    }
    final r = _tlWhole!['$s'];
    if (r == null) throw Exception('no surah');
    if (r.length != ayahCount) throw Exception('mismatch ${r.length}/$ayahCount');
    return r;
  }

  List<String> _extractTexts(dynamic d) {
    if (d is Map) {
      for (final k in const ['chapter', 'verses', 'ayahs', 'data', 'result']) {
        if (d[k] is List || d[k] is Map) {
          final r = _extractTexts(d[k]);
          if (r.isNotEmpty) return r;
        }
      }
      for (final v in d.values) {
        if (v is List) {
          final r = _extractTexts(v);
          if (r.isNotEmpty) return r;
        }
      }
      return [];
    }
    if (d is List) {
      final r = <String>[];
      for (final e in d) {
        if (e is String) {
          r.add(e);
        } else if (e is Map) {
          final v = e['text'] ?? e['transliteration'] ?? e['uccharon'];
          r.add(v is String ? v : '');
        } else {
          r.add('');
        }
      }
      return r;
    }
    return [];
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

class QcAudio {
  QcAudio(this.urls, this.segs);
  final List<String> urls;
  final Map<int, List<List<int>>> segs;
}
