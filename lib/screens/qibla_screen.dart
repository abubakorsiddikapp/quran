import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prayer_service.dart';
import '../widgets/common.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<PrayerService>();
    final qibla = p.qiblaDirection;
    return Scaffold(
      appBar: AppBar(title: const Text('কিবলা কম্পাস')),
      body: StreamBuilder<CompassEvent>(
        stream: FlutterCompass.events,
        builder: (context, snap) {
          final heading = snap.data?.heading;
          final hasSensor = heading != null;
          final h = heading ?? 0;
          final rot = (qibla - h) * math.pi / 180;
          final aligned = hasSensor && ((qibla - h + 540) % 360 - 180).abs() < 4;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                SoftCard(
                  child: Row(
                    children: [
                      const IconBadge(Icons.location_on_rounded),
                      const SizedBox(width: 12),
                      Expanded(child: Text(p.place, style: const TextStyle(fontWeight: FontWeight.w700))),
                      Text('${bn(qibla.round())}°', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: context.accent)),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 300,
                  height: 300,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: Brand.heroGradient,
                          border: Border.all(color: aligned ? Brand.gold : Colors.white24, width: aligned ? 6 : 2),
                        ),
                      ),
                      ClipOval(child: CustomPaint(size: const Size(300, 300), painter: PatternPainter(color: Brand.gold, opacity: 0.10))),
                      Transform.rotate(
                        angle: -h * math.pi / 180,
                        child: SizedBox(
                          width: 270,
                          height: 270,
                          child: Stack(
                            children: const [
                              Align(alignment: Alignment.topCenter, child: Text('উ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18))),
                              Align(alignment: Alignment.bottomCenter, child: Text('দ', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700))),
                              Align(alignment: Alignment.centerLeft, child: Text('প', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700))),
                              Align(alignment: Alignment.centerRight, child: Text('পূ', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700))),
                            ],
                          ),
                        ),
                      ),
                      Transform.rotate(
                        angle: hasSensor ? rot : qibla * math.pi / 180,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.mosque_rounded, color: Brand.gold, size: 38),
                            Container(width: 6, height: 90, decoration: BoxDecoration(gradient: Brand.goldGradient, borderRadius: BorderRadius.circular(4))),
                            const SizedBox(height: 90),
                          ],
                        ),
                      ),
                      Container(width: 18, height: 18, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white)),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  !hasSensor
                      ? 'কম্পাস সেন্সর পাওয়া যায়নি। উত্তর দিক থেকে ${bn(qibla.round())}° ঘুরলে কিবলা।'
                      : aligned
                          ? 'আপনি কিবলার দিকে মুখ করে আছেন ✓'
                          : 'ফোনটি সমান রেখে ঘুরুন — মসজিদের আইকন উপরে এলে সেটিই কিবলা।',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: aligned ? Brand.goldDeep : context.softText, fontWeight: FontWeight.w700, height: 1.5),
                ),
                const SizedBox(height: 8),
                Text('সঠিক ফলাফলের জন্য ফোনকে ৮ (∞) আকৃতিতে ঘুরিয়ে কম্পাস ক্যালিব্রেট করুন এবং ধাতব বস্তু থেকে দূরে থাকুন।',
                    textAlign: TextAlign.center, style: TextStyle(color: context.softText, fontSize: 12, height: 1.5)),
                const SizedBox(height: 12),
              ],
            ),
          );
        },
      ),
    );
  }
}
