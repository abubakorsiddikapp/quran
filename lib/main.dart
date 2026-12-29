import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'services/ads.dart';
import 'services/audio_controller.dart';
import 'services/boot.dart';
import 'services/prayer_service.dart';
import 'services/prefs.dart';
import 'services/quran_service.dart';
import 'services/remote.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.siddik.quran.audio',
      androidNotificationChannelName: 'তিলাওয়াত',
      androidNotificationOngoing: true,
    );
  } catch (_) {}
  final settings = await AppSettings.load();
  await Boot.init();
  await QuranService.instance.loadMeta();
  final remote = RemoteHub(enabled: Boot.firebaseOk)..start();
  final prayer = PrayerService(settings);
  void syncHijri() => settings.setAdminHijriMap(remote.hijriAdminMap);
  remote.addListener(syncHijri);
  syncHijri();

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: remote),
      ChangeNotifierProvider.value(value: prayer),
      ChangeNotifierProvider(
        create: (_) => AudioController()
          ..onAyah = settings.recordListen
          ..configure(
            reciterId: () => settings.reciter,
            reciterName: (id) {
              for (final r in remote.reciters) {
                if (r.id == id) return r.name;
              }
              return '';
            },
          ),
      ),
    ],
    child: const NoorApp(),
  ));

  // প্রথম ফ্রেমের পরে ভারী কাজগুলো
  AdsService.init(remote);
  prayer.init();
}
