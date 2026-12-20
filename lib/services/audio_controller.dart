import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../core/bn.dart';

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
      }
    });
  }

  bool isActive(int s) => surah == s;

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
