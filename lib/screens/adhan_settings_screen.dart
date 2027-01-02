import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../core/bn.dart';
import '../core/theme.dart';
import '../services/audio_controller.dart';
import '../services/prayer_service.dart';
import '../services/prefs.dart';
import '../widgets/common.dart';

const _adhanUrl = 'https://abubakorsiddikapp.github.io/quran/audio/adhan.mp3';
const _fajrUrl = 'https://abubakorsiddikapp.github.io/quran/audio/adhan_fajr.mp3';

/// আজানের সব সেটিংস এক জায়গায়: চালু/বন্ধ, প্রতি ওয়াক্তের আজানের সময় (ওয়াক্ত থেকে আগে/পরে), শুনে দেখা।
class AdhanSettingsScreen extends StatelessWidget {
  const AdhanSettingsScreen({super.key});

  static String offsetText(int o) => o == 0 ? 'ঠিক ওয়াক্তের সময়ে' : (o > 0 ? 'ওয়াক্তের ${bn(o)} মিনিট পরে' : 'ওয়াক্তের ${bn(-o)} মিনিট আগে');

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    final p = context.watch<PrayerService>();
    final audio = context.watch<AudioController>();
    final t = p.today;

    Widget prayerCard(Pr pr) {
      final key = pr.name;
      final off = s.adhanOffset(key);
      final def = key == 'dhuhr' ? 30 : 0;
      final on = s.notifyFor(key);
      final at = t.of(pr).add(Duration(minutes: off));
      return Opacity(
        opacity: s.adhanSound && on ? 1 : 0.55,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(prNames[pr]!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
                    Text('ওয়াক্ত শুরু: ${bnTime(t.of(pr))}', style: TextStyle(fontSize: 12.5, color: context.softText)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('আজান ${bnTime(at)}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: context.accent)),
                  Text(offsetText(off), style: TextStyle(fontSize: 11.5, color: context.softText)),
                ]),
                const SizedBox(width: 6),
                Switch(
                  value: on,
                  onChanged: (v) {
                    s.setNotifyFor(key, v);
                    p.scheduleAll();
                  },
                ),
              ]),
              Row(children: [
                Expanded(
                  child: Slider(
                    min: -30,
                    max: 90,
                    divisions: 120,
                    value: off.toDouble().clamp(-30, 90),
                    label: offsetText(off),
                    onChanged: s.adhanSound && on ? (v) => s.setAdhanOffset(key, v.round()) : null,
                    onChangeEnd: (_) => p.scheduleAll(),
                  ),
                ),
                if (off != def)
                  TextButton(
                    onPressed: () {
                      s.setAdhanOffset(key, def);
                      p.scheduleAll();
                    },
                    child: const Text('ডিফল্ট'),
                  ),
              ]),
            ]),
          ),
        ),
      );
    }

    Widget previewBtn(String url, String title, String label) => Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.read<AudioController>().previewAdhan(url, title),
            icon: Icon(audio.previewing == url ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(label),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('আজান সেটিংস')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              const IconBadge(Icons.volume_up_rounded, size: 40),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ওয়াক্তে আজান', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text('চালু থাকলে নামাজের সময় নিজে থেকে আজান বাজবে', style: TextStyle(fontSize: 12)),
                ]),
              ),
              Switch(
                value: s.adhanSound,
                onChanged: (v) {
                  s.adhanSound = v;
                  p.scheduleAll();
                },
              ),
            ]),
          ),
          const SectionTitle('প্রতি ওয়াক্তের আজানের সময়'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4, right: 4),
            child: Text(
              'স্লাইডার টেনে ঠিক করুন আজান ওয়াক্ত শুরুর কত মিনিট আগে বা পরে বাজবে। জোহর ডিফল্টভাবে ৩০ মিনিট পরে, বাকিগুলো লোকেশন অনুযায়ী ঠিক ওয়াক্তের সময়ে।',
              style: TextStyle(fontSize: 12.5, height: 1.5, color: context.softText),
            ),
          ),
          for (final pr in Pr.values) prayerCard(pr),
          const SectionTitle('আজান শুনে দেখুন'),
          Row(children: [
            previewBtn(_adhanUrl, 'আজান', 'আজান'),
            const SizedBox(width: 10),
            previewBtn(_fajrUrl, 'ফজরের আজান', 'ফজরের আজান'),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text('শুনে দেখতে ইন্টারনেট লাগবে। ওয়াক্তের আজান ইন্টারনেট ছাড়াই বাজে।', style: TextStyle(fontSize: 12, color: context.softText)),
          ),
          const SectionTitle('ফোনের অনুমতি'),
          SoftCard(
            onTap: () => Geolocator.openAppSettings(),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              const IconBadge(Icons.notifications_active_rounded, size: 40),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('নোটিফিকেশন ও অ্যালার্মের অনুমতি', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('আজান ঠিকমতো বাজতে ফোনের সেটিংসে অনুমতি দেখুন', style: TextStyle(fontSize: 12)),
                ]),
              ),
              const Icon(Icons.open_in_new_rounded, size: 20),
            ]),
          ),
        ],
      ),
    );
  }
}
