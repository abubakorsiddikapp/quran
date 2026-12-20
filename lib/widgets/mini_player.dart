import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../screens/reader_screen.dart';
import '../services/audio_controller.dart';
import '../services/quran_service.dart';

/// তিলাওয়াত চলাকালীন সব স্ক্রিনের নিচে ছোট প্লেয়ার।
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.openOnTap = true});
  final bool openOnTap;
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    if (a.surah == null) return const SizedBox.shrink();
    final meta = QuranService.instance.surah(a.surah!);
    return Material(
      color: context.isDark ? Brand.nightCard : Brand.emerald,
      child: InkWell(
        onTap: !openOnTap
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ReaderScreen(surah: a.surah!, ayah: a.index < 0 ? 1 : a.index + 1)),
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.headphones_rounded, color: Brand.gold),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('সূরা ${meta.bn}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    Text(a.index < 0 ? 'বিসমিল্লাহ' : 'আয়াত ${bn(a.index + 1)}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(onPressed: a.previous, icon: const Icon(Icons.skip_previous_rounded, color: Colors.white)),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night),
                onPressed: a.toggle,
                icon: Icon(a.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
              ),
              IconButton(onPressed: a.next, icon: const Icon(Icons.skip_next_rounded, color: Colors.white)),
              IconButton(onPressed: a.stop, icon: const Icon(Icons.close_rounded, color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
