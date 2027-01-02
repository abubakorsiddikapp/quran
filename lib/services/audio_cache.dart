import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// তিলাওয়াতের অডিও ফোনে জমা রাখা — একবার বাজালে নিজে থেকে নামে, চাইলে হাতেও নামানো/মোছা যায়।
class AudioCache extends ChangeNotifier {
  AudioCache._();
  static final AudioCache instance = AudioCache._();

  Directory? _dir;
  final Map<String, double> progress = {}; // key -> ০..১
  final Set<String> _active = {};
  final Set<String> _cancelled = {};

  Future<Directory> _root() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/audio_cache');
    if (!await d.exists()) await d.create(recursive: true);
    return _dir = d;
  }

  String _name(String url) => Uri.parse(url).path.replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '_');

  /// এই লিংকের অডিও ফোনে যে পাথে জমা হয় (ফাইল আছে কিনা না দেখেই)
  Future<String> pathFor(String url) async => '${(await _root()).path}/${_name(url)}';

  Future<File?> cached(String url) async {
    try {
      final f = File('${(await _root()).path}/${_name(url)}');
      if (await f.exists() && await f.length() > 0) return f;
    } catch (_) {}
    return null;
  }

  Future<bool> isComplete(List<String> urls) async {
    for (final u in urls) {
      if (await cached(u) == null) return false;
    }
    return urls.isNotEmpty;
  }

  // কোন সূরা কোন ক্বারীতে নামানো আছে তার তালিকা (নেট ছাড়াই দেখা ও মোছার জন্য)
  Map<String, List<String>>? _man;

  Future<File> _manFile() async => File('${(await _root()).path}/_manifest.json');

  Future<Map<String, List<String>>> _manifest() async {
    if (_man != null) return _man!;
    final m = <String, List<String>>{};
    try {
      final f = await _manFile();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map;
        j.forEach((k, v) => m[k as String] = [for (final u in (v as List)) u as String]);
      }
    } catch (_) {}
    return _man = m;
  }

  Future<void> _saveManifest() async {
    try {
      await (await _manFile()).writeAsString(jsonEncode(_man ?? {}), flush: true);
    } catch (_) {}
  }

  /// এই ক্বারীতে পুরোপুরি নামানো সূরাগুলোর তালিকা
  Future<Map<String, List<String>>> stored() async => Map.of(await _manifest());

  Future<void> record(String key, List<String> urls) async {
    final m = await _manifest();
    if (m[key]?.length == urls.length) return;
    m[key] = urls;
    await _saveManifest();
    notifyListeners();
  }

  /// একটি সূরার (নির্দিষ্ট ক্বারীর) জমা অডিও মোছা
  Future<void> deleteKey(String key) async {
    final m = await _manifest();
    final u = m.remove(key);
    if (u != null) await deleteSurah(u);
    await _saveManifest();
    notifyListeners();
  }

  bool isDownloading(String key) => _active.contains(key);

  /// চলমান ডাউনলোড বাতিল (যা নেমে গেছে তা থাকবে, বাকিটা নামবে না)
  void cancel(String key) {
    if (_active.contains(key)) {
      _cancelled.add(key);
      notifyListeners();
    }
  }

  /// সূরার সব আয়াতের অডিও ধীরে ধীরে নামায়। [key] = "সূরা_ক্বারী"।
  Future<void> downloadSurah(String key, List<String> urls) async {
    if (_active.contains(key)) return;
    _active.add(key);
    progress[key] = 0;
    notifyListeners();
    try {
      final root = await _root();
      for (var i = 0; i < urls.length; i++) {
        if (_cancelled.contains(key)) break;
        final u = urls[i];
        if (await cached(u) == null) {
          try {
            final res = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 40));
            if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
              final tmp = File('${root.path}/${_name(u)}.part');
              await tmp.writeAsBytes(res.bodyBytes, flush: true);
              await tmp.rename('${root.path}/${_name(u)}');
            }
          } catch (_) {
            // একটি ফাইল না নামলে পরেরটা চেষ্টা করা হয়; পরে আবার চাপলে বাকিটা নামবে
          }
        }
        progress[key] = (i + 1) / urls.length;
        notifyListeners();
      }
      if (!_cancelled.contains(key) && await isComplete(urls)) {
        (await _manifest())[key] = urls;
        await _saveManifest();
      }
    } finally {
      _active.remove(key);
      _cancelled.remove(key);
      progress.remove(key);
      notifyListeners();
    }
  }

  Future<void> deleteSurah(List<String> urls) async {
    for (final u in urls) {
      try {
        final f = File('${(await _root()).path}/${_name(u)}');
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    notifyListeners();
  }
}
