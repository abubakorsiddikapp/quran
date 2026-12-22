import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class QWord {
  QWord(this.rank, this.ar, this.bn, this.count);
  final int rank;
  final String ar, bn;
  final int count;
}

class WordData {
  WordData(this.words, this.total);
  final List<QWord> words;
  final int total; // কুরআনের মোট শব্দ (গণনা অনুযায়ী)
  double coverage(Iterable<int> ranks) {
    var c = 0;
    for (final r in ranks) {
      if (r >= 1 && r <= words.length) c += words[r - 1].count;
    }
    return total == 0 ? 0 : c / total * 100;
  }
}

/// সবচেয়ে বেশি আসা শব্দ: Quran.com-এর শব্দে-শব্দে ডেটা থেকে অ্যাপ নিজেই গণনা করে (একবারই, তারপর ফোনে জমা থাকে)।
/// কোনো শব্দ বা অর্থ হাতে লেখা নয়।
class WordService {
  static const _key = 'topWords_v1';

  static String _strip(String s) => s
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll('ٱ', 'ا');

  static Future<WordData?> cached() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s == null) return null;
    try {
      final j = jsonDecode(s);
      final ws = <QWord>[];
      for (final e in (j['w'] as List)) {
        ws.add(QWord(ws.length + 1, e[0], e[1], e[2]));
      }
      return WordData(ws, j['t'] as int);
    } catch (_) {
      return null;
    }
  }

  static Future<WordData> build(void Function(int done) progress, {int top = 300}) async {
    final count = <String, int>{};
    final forms = <String, Map<String, int>>{};
    final trs = <String, Map<String, int>>{};
    var total = 0;
    var done = 0;
    var next = 1;
    Future<void> worker() async {
      while (true) {
        final s = next++;
        if (s > 114) return;
        Object? err;
        for (var t = 0; t < 3; t++) {
          try {
            final r = await http
                .get(Uri.parse('https://api.quran.com/api/v4/verses/by_chapter/$s?words=true&word_fields=text_uthmani&word_translation_language=bn&language=bn&per_page=300&fields=verse_key'))
                .timeout(const Duration(seconds: 40));
            if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
            final j = jsonDecode(utf8.decode(r.bodyBytes));
            for (final v in (j['verses'] as List)) {
              for (final w in (v['words'] as List)) {
                if (w['char_type_name'] != 'word') continue;
                final u = '${w['text_uthmani'] ?? w['text'] ?? ''}';
                if (u.isEmpty) continue;
                final k = _strip(u);
                if (k.isEmpty) continue;
                total++;
                count[k] = (count[k] ?? 0) + 1;
                final f = forms.putIfAbsent(k, () => {});
                f[u] = (f[u] ?? 0) + 1;
                final tr = w['translation'];
                final tt = tr is Map ? '${tr['text'] ?? ''}'.trim() : '';
                if (tt.isNotEmpty) {
                  final m = trs.putIfAbsent(k, () => {});
                  m[tt] = (m[tt] ?? 0) + 1;
                }
              }
            }
            err = null;
            break;
          } catch (e) {
            err = e;
          }
        }
        if (err != null) throw err;
        done++;
        progress(done);
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
    String best(Map<String, int> m) => (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    final keys = count.keys.where((k) => trs.containsKey(k)).toList()..sort((a, b) => count[b]!.compareTo(count[a]!));
    final ws = <QWord>[];
    for (final k in keys.take(top)) {
      ws.add(QWord(ws.length + 1, best(forms[k]!), best(trs[k]!), count[k]!));
    }
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode({'t': total, 'w': [for (final w in ws) [w.ar, w.bn, w.count]]}));
    return WordData(ws, total);
  }
}
