import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// তিলাওয়াত প্লেয়ার — আয়াত ধরে ধরে চলে, বর্তমান আয়াতের সূচক জানায়।
class AudioController extends ChangeNotifier {
  final AudioPlayer player = AudioPlayer();
  int? surah;
  int index = 0; // আয়াতের সূচক (০ থেকে)
  bool playing = false;
  String? error;
  StreamSubscription? _a, _b;

  AudioController() {
    _a = player.currentIndexStream.listen((i) {
      if (i != null && i != index) {
        index = i;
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

  Future<void> playSurah(int s, List<String> urls, {int start = 0}) async {
    try {
      error = null;
      surah = s;
      index = start;
      final src = ConcatenatingAudioSource(
        children: urls.map((u) => AudioSource.uri(Uri.parse(u))).toList(),
      );
      await player.setAudioSource(src, initialIndex: start);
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
