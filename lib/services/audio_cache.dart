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
