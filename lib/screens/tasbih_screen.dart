import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/prefs.dart';

class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final target = s.tasbihTarget;
    final count = s.tasbihCount;
    final progress = target == 0 ? 0.0 : (count % target) / target;
    final rounds = target == 0 ? 0 : count ~/ target;

    return Scaffold(
      appBar: AppBar(
        title: const Text('তাসবীহ কাউন্টার'),
        actions: [
          IconButton(
            tooltip: 'রিসেট',
            onPressed: () => s.tasbihCount = 0,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final t in [33, 99, 100, 313, 1000])
                  ChoiceChip(label: Text(bn(t)), selected: target == t, onSelected: (_) => s.tasbihTarget = t),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                s.tasbihCount = count + 1;
                if (target > 0 && (count + 1) % target == 0) HapticFeedback.heavyImpact();
              },
              child: SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: CircularProgressIndicator(value: progress, strokeWidth: 10, color: Brand.gold, backgroundColor: Brand.gold.withAlpha(40)),
                    ),
                    Container(
                      width: 240,
                      height: 240,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Brand.heroGradient),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(bn(count), style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w800)),
                          Text('লক্ষ্য ${bn(target)}', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('সম্পন্ন চক্র: ${bn(rounds)}', style: TextStyle(color: context.softText, fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('গোল বোতামে চাপ দিয়ে গণনা করুন', style: TextStyle(color: context.softText)),
          ],
        ),
      ),
    );
  }
}
