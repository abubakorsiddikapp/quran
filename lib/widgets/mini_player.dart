import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../screens/reader_screen.dart';
import '../services/audio_controller.dart';
import '../services/quran_service.dart';

/// তিলাওয়াত চলাকালীন সব স্ক্রিনের নিচে প্রিমিয়াম প্লেয়ার: উপরে নাম ও ক্বারী, মাঝে অগ্রগতি, নিচে কন্ট্রোল।
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.openOnTap = true});
  final bool openOnTap;
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    if (a.surah == null) return const SizedBox.shrink();
    final meta = QuranService.instance.surah(a.surah!);
    final sub = a.index < 0 ? 'বিসমিল্লাহ' : 'আয়াত ${bn(a.index + 1)} / ${bn(meta.ayahs)}';
    return Container(
      decoration: BoxDecoration(
        gradient: Brand.heroGradient,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(top: BorderSide(color: Brand.gold.withOpacity(0.55), width: 1.2)),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, -3))],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: !openOnTap
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ReaderScreen(surah: a.surah!, ayah: a.index < 0 ? 1 : a.index + 1)),
                          ),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.gold.withOpacity(0.18), border: Border.all(color: Brand.gold.withOpacity(0.6))),
                    child: const Icon(Icons.graphic_eq_rounded, color: Brand.gold, size: 22),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('সূরা ${meta.bn}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 6),
                    const Row(children: [SpeedButton(mini: true), SizedBox(width: 6), SleepButton(mini: true)]),
                  ]),
                ),
                IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 36, minHeight: 44), onPressed: a.previous, iconSize: 30, icon: const Icon(Icons.skip_previous_rounded, color: Colors.white)),
                IconButton.filled(
                  iconSize: 30,
                  style: IconButton.styleFrom(backgroundColor: Brand.gold, foregroundColor: Brand.night, fixedSize: const Size(50, 50), padding: EdgeInsets.zero),
                  onPressed: a.toggle,
                  icon: Icon(a.playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                ),
                IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 36, minHeight: 44), onPressed: a.next, iconSize: 30, icon: const Icon(Icons.skip_next_rounded, color: Colors.white)),
                IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 34, minHeight: 44), onPressed: a.stop, tooltip: 'বন্ধ করুন', iconSize: 22, icon: const Icon(Icons.close_rounded, color: Colors.white70)),
              ]),
            ),
            _Progress(a: a),
          ],
        ),
      ),
    );
  }
}

/// বর্তমান আয়াতের অগ্রগতি (সরু বার)
class _Progress extends StatelessWidget {
  const _Progress({required this.a});
  final AudioController a;
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: a.player.createPositionStream(minPeriod: const Duration(milliseconds: 200), maxPeriod: const Duration(milliseconds: 400)),
      builder: (context, snap) {
        final d = a.player.duration?.inMilliseconds ?? 0;
        final p = (snap.data ?? Duration.zero).inMilliseconds;
        final v = d <= 0 ? 0.0 : (p / d).clamp(0.0, 1.0);
        return SizedBox(
          height: 4,
          child: LayoutBuilder(builder: (context, c) => Stack(children: [
                Container(color: Colors.white24),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  width: c.maxWidth * v,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Brand.gold, Color(0xFFF3D98B)]),
                    boxShadow: [BoxShadow(color: Brand.gold.withOpacity(0.6), blurRadius: 6)],
                  ),
                ),
              ])),
        );
      },
    );
  }
}

String speedLabel(double v) => '${bn(v.toString().replaceAll(RegExp(r'\.0$'), ''))}x';

/// তিলাওয়াতের গতি বাছাই (ধীরে / স্বাভাবিক / দ্রুত)
class SpeedButton extends StatelessWidget {
  const SpeedButton({super.key, this.compact = false, this.mini = false});
  final bool compact, mini;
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
      child: mini
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(12), border: Border.all(color: Brand.gold.withOpacity(0.6))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.speed_rounded, size: 13, color: Brand.gold),
                const SizedBox(width: 3),
                Text(a.speed == 1.0 ? '১x' : speedLabel(a.speed), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
              ]),
            )
          : Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14, vertical: compact ? 8 : 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Brand.gold.withOpacity(0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.speed_rounded, size: 17, color: Brand.gold),
          const SizedBox(width: 6),
          Text('গতি: ${a.speed == 1.0 ? 'স্বাভাবিক' : speedLabel(a.speed)}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const Icon(Icons.arrow_drop_down_rounded, color: Colors.white70, size: 20),
        ]),
      ),
    );
  }
}

/// স্লিপ টাইমার: নির্দিষ্ট সময় পর তিলাওয়াত নিজে থেমে যায়
class SleepButton extends StatelessWidget {
  const SleepButton({super.key, this.mini = false});
  final bool mini;
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    final on = a.sleepAt != null;
    return PopupMenuButton<int>(
      tooltip: 'স্লিপ টাইমার',
      onSelected: (m) async {
        if (m == -1) {
          final c = TextEditingController();
          final v = await showDialog<int>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('নিজের টাইমার'),
              content: TextField(
                controller: c,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'কত মিনিট পর বন্ধ হবে?', hintText: 'যেমন: ২০', suffixText: 'মিনিট'),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
                FilledButton(
                  onPressed: () {
                    const bnD = '০১২৩৪৫৬৭৮৯';
                    final t = c.text.trim().split('').map((ch) => bnD.contains(ch) ? '${bnD.indexOf(ch)}' : ch).join();
                    final n = int.tryParse(t);
                    Navigator.pop(ctx, (n != null && n > 0) ? (n > 720 ? 720 : n) : null);
                  },
                  child: const Text('চালু করুন'),
                ),
              ],
            ),
          );
          if (v != null) {
            a.setSleepTimer(Duration(minutes: v));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${bn(v)} মিনিট পর তিলাওয়াত বন্ধ হবে')));
            }
          }
          return;
        }
        a.setSleepTimer(m == 0 ? null : Duration(minutes: m));
      },
      itemBuilder: (_) => [
        if (on) const PopupMenuItem(value: 0, child: Text('টাইমার বন্ধ করুন')),
        for (final m in const [10, 15, 30, 45, 60]) PopupMenuItem(value: m, child: Text('${bn(m)} মিনিট পর বন্ধ')),
        const PopupMenuItem(value: -1, child: Row(children: [Icon(Icons.edit_rounded, size: 18), SizedBox(width: 10), Text('নিজের সময় লিখুন (মিনিট)')])),
      ],
      child: mini
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: on ? Brand.gold.withOpacity(0.25) : Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Brand.gold.withOpacity(on ? 0.95 : 0.6)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(on ? Icons.bedtime_rounded : Icons.bedtime_outlined, size: 13, color: Brand.gold),
                const SizedBox(width: 3),
                Text('টাইমার', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
              ]),
            )
          : Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: on ? Brand.gold.withOpacity(0.25) : Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Brand.gold.withOpacity(on ? 0.95 : 0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(on ? Icons.bedtime_rounded : Icons.bedtime_outlined, size: 17, color: Brand.gold),
          const SizedBox(width: 6),
          Text(on ? 'টাইমার চালু' : 'ঘুমের টাইমার', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const Icon(Icons.arrow_drop_down_rounded, color: Colors.white70, size: 20),
        ]),
      ),
    );
  }
}
