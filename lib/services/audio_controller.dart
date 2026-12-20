import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../core/bn.dart';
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
  String Function()? _reciterId;
  String Function(String id)? _reciterName;

  /// নির্বাচিত ক্বারীর তথ্য জানার জন্য — সূরা শেষ হলে পরের সূরা নিজে চালাতে লাগে।
  void configure({required String Function() reciterId, required String Function(String id) reciterName}) {
    _reciterId = reciterId;
    _reciterName = reciterName;
  }
  StreamSubscription? _a, _b;

  AudioController() {
    _a = player.currentIndexStream.listen((i) {
      if (i == null) return;
      final ai = i - _offset;
      if (ai != index) {
        index = ai;
        notifyListeners();
      }
    });
    _b = player.playerStateStream.listen((st) {
      final p = st.playing && st.processingState != ProcessingState.completed;
      if (p != playing) {
        playing = p;
        notifyListeners();
      }
      if (st.processingState == ProcessingState.completed) {
        playing = false;
        notifyListeners();
        _autoNext();
      }
    });
  }

  bool isActive(int s) => surah == s;

  /// একটি সূরা শেষ হলে পরের সূরা (১১৪ পর্যন্ত) নিজে থেকে শুরু হয়।
  Future<void> _autoNext() async {
    final s = surah;
    if (_advancing || s == null || s >= 114 || _reciterId == null) return;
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
      surah = s;
      _offset = bismillahUrl != null ? 1 : 0;
      index = start == 0 && bismillahUrl != null ? -1 : start;
      final children = <AudioSource>[
        if (bismillahUrl != null)
          AudioSource.uri(Uri.parse(bismillahUrl),
              tag: MediaItem(id: 'b_$s', title: 'বিসমিল্লাহ', album: 'সূরা $surahName', artist: reciterName)),
        for (var i = 0; i < urls.length; i++)
          AudioSource.uri(Uri.parse(urls[i]),
              tag: MediaItem(id: 'a_${s}_$i', title: 'সূরা $surahName • আয়াত ${bn(i + 1)}', album: 'কুরআন', artist: reciterName)),
      ];
      final initial = (start == 0 && bismillahUrl != null) ? 0 : start + _offset;
      await player.setAudioSource(ConcatenatingAudioSource(children: children), initialIndex: initial);
      notifyListeners();
      await player.play();
    } catch (e) {
      error = 'অডিও চালানো যায়নি। ইন্টারনেট ও ক্বারী নির্বাচন দেখুন।';
      playing = false;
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
    _a?.cancel();
    _b?.cancel();
    player.dispose();
    super.dispose();
  }
}
