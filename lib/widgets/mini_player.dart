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
              const SpeedButton(compact: true),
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

String speedLabel(double v) => '${bn(v.toString().replaceAll(RegExp(r'\.0$'), ''))}x';

/// তিলাওয়াতের গতি বাছাই (ধীরে / স্বাভাবিক / দ্রুত)
class SpeedButton extends StatelessWidget {
  const SpeedButton({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    return PopupMenuButton<double>(
      tooltip: 'গতি',
      onSelected: a.setSpeed,
      itemBuilder: (_) => [
        for (final v in AudioController.speeds)
          PopupMenuItem(
            value: v,
            child: Row(children: [
              Icon(v == a.speed ? Icons.check_circle_rounded : Icons.circle_outlined, size: 18),
              const SizedBox(width: 10),
              Text(v == 1.0 ? 'স্বাভাবিক' : speedLabel(v)),
            ]),
          ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14, vertical: compact ? 4 : 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Brand.gold.withOpacity(0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.speed_rounded, size: 16, color: Brand.gold),
          const SizedBox(width: 4),
          Text(speedLabel(a.speed), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
      ),
    );
  }
}
