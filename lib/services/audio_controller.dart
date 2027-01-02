import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../core/bn.dart';
import 'audio_cache.dart';
import 'quran_service.dart';

/// তিলাওয়াত প্লেয়ার — আয়াত ধরে ধরে চলে, বর্তমান আয়াতের সূচক জানায়।
/// সূরা ফাতিহা ও তাওবা ছাড়া প্রতিটি সূরার শুরুতে বিসমিল্লাহর অডিও আলাদা করে বাজে
/// (index = -1 মানে বিসমিল্লাহ চলছে)। নোটিফিকেশন বার/লক স্ক্রিন থেকেও নিয়ন্ত্রণ করা যায়।
class AudioController extends ChangeNotifier {
  final AudioPlayer player = AudioPlayer();
  int? surah;
  int index = 0; // আয়াতের সূচক (০ থেকে); -১ = বিসমিল্লাহ
  bool playing = false;
  String? error;
  int _offset = 0;
  bool _advancing = false;
  bool _hifz = false;
  bool get hifz => _hifz;
  String Function()? _reciterId;
  String Function(String id)? _reciterName;

  /// নির্বাচিত ক্বারীর তথ্য জানার জন্য — সূরা শেষ হলে পরের সূরা নিজে চালাতে লাগে।
  void configure({required String Function() reciterId, required String Function(String id) reciterName}) {
    _reciterId = reciterId;
    _reciterName = reciterName;
  }
  StreamSubscription? _a, _b;

  /// ব্যবহারকারী সত্যিই যে আয়াতটি শুনেছে (সূরা, আয়াত নম্বর ১ থেকে) — একটি আয়াতে টানা কিছুক্ষণ বাজলেই শুধু জানানো হয়।
  /// এটাই "সর্বশেষ পঠিত" ও দৈনিক লক্ষ্যের একমাত্র উৎস; তাই দ্রুত স্কিপ করলে বা শুধু ডাউনলোড করলে কিছু যোগ হয় না।
  void Function(int surah, int ayah)? onAyah;
  String? _lastReported;
  Timer? _listenTimer;

  /// শেষবার অডিওতে কিছু ঘটার সময় — রিডার পেজ এর পরপর স্ক্রলকে "সর্বশেষ পঠিত" হিসেবে ধরে না।
  DateTime lastActivity = DateTime.fromMillisecondsSinceEpoch(0);

  void _armListen() {
    _listenTimer?.cancel();
    _listenTimer = null;
    lastActivity = DateTime.now();
    final s = surah;
    if (s == null || _hifz || !playing || index < 0) return;
    final ayah = index + 1;
    final k = '$s:$ayah';
    if (_lastReported == k) return;
    _listenTimer = Timer(const Duration(milliseconds: 1500), () {
      if (surah == s && index + 1 == ayah && playing && !_hifz && _lastReported != k) {
        _lastReported = k;
        onAyah?.call(s, ayah);
      }
    });
  }

  /// তিলাওয়াতের গতি (০.৫x – ২x); ফোনে মনে রাখা হয়।
  double speed = 1.0;
  static const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  Future<void> setSpeed(double v) async {
    speed = v;
    notifyListeners();
    try {
      await player.setSpeed(v);
    } catch (_) {}
    try {
      (await SharedPreferences.getInstance()).setDouble('audioSpeed', v);
    } catch (_) {}
  }

  Future<void> _loadSpeed() async {
    try {
      final v = (await SharedPreferences.getInstance()).getDouble('audioSpeed');
      if (v != null && v != speed) {
        speed = v;
        await player.setSpeed(v);
        notifyListeners();
      }
    } catch (_) {}
  }

  AudioController() {
    _loadSpeed();
    _a = player.currentIndexStream.listen((i) {
      if (i == null) return;
      final ai = i - _offset;
      if (ai != index) {
        index = ai;
        notifyListeners();
      }
      _armListen();
    });
    _b = player.playerStateStream.listen((st) {
      final p = st.playing && st.processingState != ProcessingState.completed;
      if (p != playing) {
        playing = p;
        notifyListeners();
        _armListen();
      }
      if (st.processingState == ProcessingState.completed) {
        playing = false;
        notifyListeners();
        _autoNext();
      }
    });
  }

  // ---- স্লিপ টাইমার ----
  Timer? _sleep;
  DateTime? sleepAt;

  void setSleepTimer(Duration? d) {
    _sleep?.cancel();
    _sleep = null;
    sleepAt = null;
    if (d != null) {
      sleepAt = DateTime.now().add(d);
      _sleep = Timer(d, () {
        sleepAt = null;
        player.pause();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  Uri? _art;

  /// নোটিফিকেশন/লক-স্ক্রিনে বড় করে দেখানোর কভার (অ্যাপ আইকন)।
  Future<Uri?> _cover() async {
    if (_art != null) return _art;
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/cover.png');
      if (!await f.exists()) {
        final b = await rootBundle.load('assets/icon/cover.png');
        await f.writeAsBytes(b.buffer.asUint8List(), flush: true);
      }
      _art = Uri.file(f.path);
    } catch (_) {}
    return _art;
  }

  bool isActive(int s) => surah == s;

  /// একটি সূরা শেষ হলে পরের সূরা (১১৪ পর্যন্ত) নিজে থেকে শুরু হয়।
  Future<void> _autoNext() async {
    final s = surah;
    if (_hifz || _advancing || s == null || s >= 114 || _reciterId == null) return;
    _advancing = true;
    try {
      await playSurahById(s + 1);
    } catch (_) {
      // নেট না থাকলে এখানেই থামে
    } finally {
      _advancing = false;
    }
  }

  Future<void> playSurahById(int s, {int start = 0}) async {
    final q = QuranService.instance;
    final rid = _reciterId!();
    final urls = await q.loadAudio(s, rid);
    String? bis;
    if (s != 1 && s != 9) {
      try {
        bis = (await q.loadAudio(1, rid)).first;
      } catch (_) {}
    }
    await playSurah(s, urls,
        start: start, bismillahUrl: bis, surahName: q.surah(s).bn, reciterName: _reciterName!(rid));
  }

  /// [start] = আয়াতের সূচক (০ থেকে)। [bismillahUrl] থাকলে ও start == 0 হলে বিসমিল্লাহ দিয়ে শুরু হয়।
  Future<void> playSurah(
    int s,
    List<String> urls, {
    int start = 0,
    String? bismillahUrl,
    String surahName = '',
    String reciterName = '',
  }) async {
    try {
      error = null;
      _hifz = false;
      surah = s;
      _offset = bismillahUrl != null ? 1 : 0;
      index = start == 0 && bismillahUrl != null ? -1 : start;
      _lastReported = null;
      final cache = AudioCache.instance;
      final art = await _cover();
      Future<AudioSource> src(String url, MediaItem tag) async {
        final f = await cache.cached(url);
        return f != null ? AudioSource.file(f.path, tag: tag) : AudioSource.uri(Uri.parse(url), tag: tag);
      }

      final children = <AudioSource>[
        if (bismillahUrl != null)
          await src(bismillahUrl, MediaItem(id: 'b_$s', title: s == 1 ? 'আউযুবিল্লাহ' : 'বিসমিল্লাহ', album: 'সূরা $surahName', artist: reciterName, artUri: art)),
        for (var i = 0; i < urls.length; i++)
          await src(urls[i],
              MediaItem(id: 'a_${s}_$i', title: 'সূরা $surahName • আয়াত ${bn(i + 1)}', album: 'কুরআন', artist: reciterName, artUri: art)),
      ];
      final initial = (start == 0 && bismillahUrl != null) ? 0 : start + _offset;
      await player.setAudioSource(ConcatenatingAudioSource(children: children), initialIndex: initial);
      notifyListeners();
      // ডাউনলোড শুধু ব্যবহারকারী নিজে বোতাম চাপলেই হয় — শোনার সময় নিজে থেকে কিছু নামে না
      // await করা হয় না: play() সূরা শেষ না হওয়া পর্যন্ত ফেরে না, তাতে পরের সূরা আটকে যেত
      player.play().catchError((_) {});
    } catch (e) {
      error = 'অডিও চালানো যায়নি। ইন্টারনেট ও ক্বারী নির্বাচন দেখুন।';
      playing = false;
      notifyListeners();
    }
  }

  /// হিফজ মোড: নির্দিষ্ট আয়াতগুলো (পুনরাবৃত্তিসহ) পরপর বাজায়। [ayahs] ও [urls] একই দৈর্ঘ্যের।
  Future<void> playSequence(List<int> ayahs, List<String> urls, {required String title, String reciterName = ''}) async {
    try {
      error = null;
      _hifz = true;
      surah = null;
      _offset = 0;
      index = 0;
      final cache = AudioCache.instance;
      final art = await _cover();
      final children = <AudioSource>[];
      for (var i = 0; i < urls.length; i++) {
        final tag = MediaItem(id: 'h_${DateTime.now().microsecondsSinceEpoch}_$i', title: '$title • আয়াত ${bn(ayahs[i])}', album: 'হিফজ মোড', artist: reciterName, artUri: art);
        final f = await cache.cached(urls[i]);
        children.add(f != null ? AudioSource.file(f.path, tag: tag) : AudioSource.uri(Uri.parse(urls[i]), tag: tag));
      }
      await player.setAudioSource(ConcatenatingAudioSource(children: children), initialIndex: 0);
      notifyListeners();
      player.play().catchError((_) {});
    } catch (e) {
      error = 'অডিও চালানো যায়নি। ইন্টারনেট দেখুন।';
      playing = false;
      notifyListeners();
    }
  }

  /// সেটিংস থেকে আজান শুনে দেখা (অ্যাপের সাইট থেকে শোনা যায়, তাই ইন্টারনেট লাগে)।
  String? previewing;
  Future<void> previewAdhan(String asset, String title) async {
    if (previewing == asset && player.playing) {
      await stop();
      previewing = null;
      notifyListeners();
      return;
    }
    try {
      _hifz = true;
      surah = null;
      _offset = 0;
      previewing = asset;
      await player.setAudioSource(AudioSource.uri(Uri.parse(asset), tag: MediaItem(id: 'adhan_$asset', title: title, album: 'আজান', artUri: await _cover())));
      notifyListeners();
      player.play().then((_) {
        if (previewing == asset) {
          previewing = null;
          notifyListeners();
        }
      }).catchError((_) {});
    } catch (_) {
      previewing = null;
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> next() => player.seekToNext();
  Future<void> previous() => player.seekToPrevious();

  Future<void> stop() async {
    await player.stop();
    surah = null;
    playing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _listenTimer?.cancel();
    _a?.cancel();
    _b?.cancel();
    player.dispose();
    super.dispose();
  }
}
