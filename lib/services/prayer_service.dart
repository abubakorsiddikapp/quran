import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/bn.dart';
import 'districts.dart';
import 'prefs.dart';
import 'quran_service.dart';

enum Pr { fajr, dhuhr, asr, maghrib, isha }

const prNames = {
  Pr.fajr: 'ফজর',
  Pr.dhuhr: 'জোহর',
  Pr.asr: 'আসর',
  Pr.maghrib: 'মাগরিব',
  Pr.isha: 'এশা',
};

class DayTimes {
  final DateTime date, fajr, sunrise, dhuhr, asr, maghrib, isha;
  DayTimes(this.date, this.fajr, this.sunrise, this.dhuhr, this.asr, this.maghrib, this.isha);

  DateTime of(Pr p) {
    switch (p) {
      case Pr.fajr:
        return fajr;
      case Pr.dhuhr:
        return dhuhr;
      case Pr.asr:
        return asr;
      case Pr.maghrib:
        return maghrib;
      case Pr.isha:
        return isha;
    }
  }
}

class NextPrayer {
  final Pr prayer;
  final DateTime time;
  NextPrayer(this.prayer, this.time);
}

/// নামাজের সময় হিসাব (adhan — করাচি পদ্ধতি, হানাফী আসর), লোকেশন ও আজানের নোটিফিকেশন।
class PrayerService extends ChangeNotifier {
  PrayerService(this.s) {
    lat = s.savedLat ?? 23.8103;
    lng = s.savedLng ?? 90.4125;
    place = s.savedPlace.isNotEmpty ? s.savedPlace : 'ঢাকা, বাংলাদেশ';
  }
  final AppSettings s;

  double lat = 23.8103;
  double lng = 90.4125;
  String place = 'ঢাকা, বাংলাদেশ';
  bool locating = false;

  final _np = FlutterLocalNotificationsPlugin();
  bool _notifReady = false;

  DayTimes timesFor(DateTime d) {
    final params = CalculationMethod.karachi.getParameters();
    params.madhab = s.asrHanafi ? Madhab.hanafi : Madhab.shafi;
    final pt = PrayerTimes(Coordinates(lat, lng), DateComponents.from(d), params);
    return DayTimes(
      DateTime(d.year, d.month, d.day),
      pt.fajr.toLocal(),
      pt.sunrise.toLocal(),
      pt.dhuhr.toLocal(),
      pt.asr.toLocal(),
      pt.maghrib.toLocal(),
      pt.isha.toLocal(),
    );
  }

  DayTimes get today => timesFor(DateTime.now());

  NextPrayer next([DateTime? now]) {
    now ??= DateTime.now();
    final t = timesFor(now);
    for (final p in Pr.values) {
      if (t.of(p).isAfter(now)) return NextPrayer(p, t.of(p));
    }
    final tm = timesFor(now.add(const Duration(days: 1)));
    return NextPrayer(Pr.fajr, tm.fajr);
  }

  /// এখন চলমান ওয়াক্ত (ফজরের আগে হলে আগের দিনের এশা)।
  Pr current([DateTime? now]) {
    now ??= DateTime.now();
    final t = timesFor(now);
    Pr cur = Pr.isha;
    for (final p in Pr.values) {
      if (!t.of(p).isAfter(now)) cur = p;
    }
    return cur;
  }

  double get qiblaDirection => Qibla(Coordinates(lat, lng)).direction;

  Future<void> init() async {
    await _initNotifications();
    if (s.autoLocation) await refreshLocation();
    await scheduleAll();
  }

  void setDistrict(District d) {
    s.autoLocation = false;
    lat = d.lat;
    lng = d.lng;
    place = '${d.bn}, বাংলাদেশ';
    s.saveCountry('BD');
    s.saveLocation(lat, lng, place);
    notifyListeners();
    scheduleAll();
  }

  Future<void> refreshLocation() async {
    try {
      locating = true;
      notifyListeners();
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      lat = pos.latitude;
      lng = pos.longitude;
      place = await _reverse(lat, lng);
      s.saveLocation(lat, lng, place);
    } catch (e) {
      debugPrint('location: $e');
    } finally {
      locating = false;
      notifyListeners();
      scheduleAll();
    }
  }

  Future<String> _reverse(double la, double ln) async {
    try {
      final p = (await placemarkFromCoordinates(la, ln)).first;
      final city = (p.locality?.isNotEmpty ?? false)
          ? p.locality!
          : (p.subAdministrativeArea ?? p.administrativeArea ?? '');
      final country = p.country ?? '';
      s.saveCountry(p.isoCountryCode ?? '');
      final out = [city, country].where((e) => e.isNotEmpty).join(', ');
      return out.isEmpty ? place : out;
    } catch (_) {
      return place;
    }
  }

  // ---------------- নোটিফিকেশন ----------------
  Future<void> _initNotifications() async {
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.UTC); // আমরা পরম সময় (instant) দিয়ে শিডিউল করি
      await _np.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ));
      final a = _np.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await a?.requestNotificationsPermission();
      _notifReady = true;
    } catch (e) {
      debugPrint('notif init: $e');
    }
  }

  bool? _hasAdhanFile;
  bool? _hasFajrFile;

  /// assets/adhan/adhan.mp3 থাকলে আজানের শব্দ নোটিফিকেশনে বাজবে (ফাইল না থাকলে সাধারণ শব্দ)।
  Future<bool> _adhanFile() async {
    if (_hasAdhanFile != null) return _hasAdhanFile!;
    try {
      await rootBundle.load('assets/adhan/adhan.mp3');
      _hasAdhanFile = true;
    } catch (_) {
      _hasAdhanFile = false;
    }
    return _hasAdhanFile!;
  }

  /// আজকের আয়াত (নির্বাচিত তালিকা থেকে; পাঠ্য আসে অ্যাপের কুরআনের ডেটা থেকে, নিজে লেখা নয়)
  static const dailyRefs = [
    '2:255', '2:286', '13:28', '94:5', '94:6', '65:2', '65:3', '39:53', '2:152', '2:153', '2:186', '3:139',
    '3:173', '9:51', '40:60', '2:216', '20:114', '14:7', '49:13', '16:128', '33:41', '2:201', '3:159',
  ];

  Future<void> scheduleDailyAyah() async {
    if (!_notifReady) return;
    try {
      for (var d = 0; d < 31; d++) {
        await _np.cancel(1000 + d);
      }
      if (!s.dailyAyahOn) return;
      final q = QuranService.instance;
      // নেট থাকতেই দরকারি সূরাগুলো ফোনে নামিয়ে রাখি — যাতে পরে অফলাইনেও আয়াত আসে
      for (final r in dailyRefs) {
        final sn = int.parse(r.split(':').first);
        try {
          if (!await q.isCached(sn)) await q.loadText(sn);
        } catch (_) {}
      }
      final now = DateTime.now();
      for (var d = 0; d < 30; d++) {
        final day = now.add(Duration(days: d));
        final at = DateTime(day.year, day.month, day.day, s.dailyAyahMin ~/ 60, s.dailyAyahMin % 60);
        if (!at.isAfter(now)) continue;
        final doy = day.difference(DateTime(day.year, 1, 1)).inDays;
        final ref = dailyRefs[doy % dailyRefs.length].split(':');
        final sn = int.parse(ref[0]);
        final an = int.parse(ref[1]);
        final meta = q.surah(sn);
        final title = 'আজকের আয়াত • সূরা ${meta.bn} ${bn(sn)}:${bn(an)}';
        var short = 'আজকের আয়াতটি পড়তে অ্যাপ খুলুন।';
        var body = short;
        try {
          final list = await q.loadText(sn);
          final a = list.firstWhere((x) => x.n == an);
          short = a.bn.length > 110 ? '${a.bn.substring(0, 110)}…' : a.bn;
          body = '${a.ar}\n\n${a.bn}';
        } catch (_) {
          // টেক্সট না পেলে শুধু সূরা-আয়াত নম্বরসহ স্মরণ করানো হয় (কোনো টেক্সট বানানো হয় না)
        }
        try {
          await _np.zonedSchedule(
            1000 + d,
            title,
            short,
            tz.TZDateTime.from(at, tz.UTC),
            NotificationDetails(
              android: AndroidNotificationDetails(
                'daily_ayah_v1',
                'আজকের আয়াত',
                channelDescription: 'প্রতিদিন একটি আয়াত',
                importance: Importance.high,
                priority: Priority.high,
                styleInformation: BigTextStyleInformation(body),
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('daily ayah: $e');
    }
  }

  Future<bool> _fajrFile() async {
    if (_hasFajrFile != null) return _hasFajrFile!;
    try {
      await rootBundle.load('assets/adhan/adhan_fajr.mp3');
      _hasFajrFile = true;
    } catch (_) {
      _hasFajrFile = false;
    }
    return _hasFajrFile!;
  }

  static const _adhanCh = MethodChannel('noor/adhan');

  /// চলমান আজান বন্ধ (নোটিফিকেশনের বাটনও একই কাজ করে)
  Future<void> stopAdhan() async {
    try {
      await _adhanCh.invokeMethod('stop');
    } catch (_) {}
  }

  /// আজান সার্ভিসের অবস্থা (কয়টি আজান নির্ধারিত, পরেরটি কখন, শেষ ত্রুটি) — পরীক্ষার জন্য
  Future<String> adhanStatus() async {
    try {
      final m = Map<String, dynamic>.from(await _adhanCh.invokeMethod('status') as Map);
      final cnt = m['count'] ?? 0;
      final next = (m['next'] ?? 0) as int;
      final last = (m['lastFire'] ?? 0) as int;
      final err = '${m['err'] ?? ''}';
      final nx = next == 0 ? 'নেই' : bnTime(DateTime.fromMillisecondsSinceEpoch(next));
      final lf = last == 0 ? 'এখনো বাজেনি' : bnTime(DateTime.fromMillisecondsSinceEpoch(last));
      final why = '${m['stopWhy'] ?? ''}';
      final stopAt = (m['stopAt'] ?? 0) as int;
      final sw = why.isEmpty ? '' : '\nশেষ আজান থামার কারণ: $why (${bnTime(DateTime.fromMillisecondsSinceEpoch(stopAt))})';
      return 'নির্ধারিত আজান: ${bn(cnt)}টি • পরেরটি: $nx • শেষবার চালু: $lf${err.isEmpty ? '' : '\nত্রুটি: $err'}$sw';
    } catch (e) {
      return 'আজান সার্ভিস পাওয়া যায়নি ($e)';
    }
  }

  Future<String> adhanTest(String raw) async {
    try {
      await _adhanCh.invokeMethod('playNow', {'raw': raw});
      await Future.delayed(const Duration(seconds: 2));
      return await adhanStatus();
    } catch (e) {
      return 'সার্ভিস চালু করা যায়নি: $e';
    }
  }

  bool _schedBusy = false;
  bool _schedAgain = false;

  /// একসাথে একাধিকবার (অ্যাপ খোলা/লোকেশন/সেটিংস) ডাকলে অ্যালার্ম মুছে-বসানোর মাঝে জট না লাগে, তাই একটার পর একটা চলে।
  Future<void> scheduleAll() async {
    if (_schedBusy) {
      _schedAgain = true;
      return;
    }
    _schedBusy = true;
    try {
      do {
        _schedAgain = false;
        await _scheduleAllNow();
      } while (_schedAgain);
    } finally {
      _schedBusy = false;
    }
  }

  Future<void> _scheduleAllNow() async {
    if (!_notifReady) return;
    try {
      // শুধু নামাজের আইডি (০–৫৯) বাতিল; আজকের আয়াতের (১০০০+) নোটিফিকেশন আলাদা
      for (var i = 0; i < 60; i++) {
        await _np.cancel(i);
      }
      try {
        await _adhanCh.invokeMethod('cancelAll');
      } catch (_) {}
      final nativeItems = <Map<String, Object>>[];
      final now = DateTime.now();
      final withAdhan = s.adhanSound && await _adhanFile();
      final withFajr = s.adhanSound && await _fajrFile();
      final plain = const NotificationDetails(
        android: AndroidNotificationDetails(
          'prayer_times',
          'নামাজের সময়',
          channelDescription: 'ওয়াক্ত হলে স্মরণ করিয়ে দেয়',
          importance: Importance.max,
          priority: Priority.high,
        ),
      );
      final adhanDetails = NotificationDetails(
        android: withAdhan
            ? const AndroidNotificationDetails(
                'prayer_adhan_v1',
                'আজান',
                channelDescription: 'ওয়াক্ত হলে আজান বাজে',
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
                sound: RawResourceAndroidNotificationSound('adhan'),
                audioAttributesUsage: AudioAttributesUsage.alarm,
              )
            : plain.android!,
      );
      final fajrDetails = withFajr
          ? const NotificationDetails(
              android: AndroidNotificationDetails(
                'prayer_adhan_fajr_v1',
                'ফজরের আজান',
                channelDescription: 'ফজরের ওয়াক্তে আজান বাজে',
                importance: Importance.max,
                priority: Priority.high,
                playSound: true,
                sound: RawResourceAndroidNotificationSound('adhan_fajr'),
                audioAttributesUsage: AudioAttributesUsage.alarm,
              ),
            )
          : plain;
      for (var d = 0; d < 14; d++) {
        final t = timesFor(now.add(Duration(days: d)));
        for (final p in Pr.values) {
          if (!s.notifyFor(p.name)) continue;
          final at = t.of(p);
          if (!at.isAfter(now)) continue;
          final id = d * 10 + p.index;
          final when = tz.TZDateTime.from(at, tz.UTC);
          final details = p == Pr.fajr ? fajrDetails : adhanDetails;
          final nativeOk = p == Pr.fajr ? withFajr : withAdhan;
          if (d >= 6 && !nativeOk) continue; // সাধারণ নোটিফিকেশনের আইডি ০–৫৯ এর মধ্যে রাখতে
          final title = '${prNames[p]} নামাজের সময় হয়েছে';
          final body = 'এখন ${bnTime(at)} — $place';
          // আজান থাকলে নেটিভ সার্ভিসে (টানলে/খুললে থামে না); না থাকলে সাধারণ নোটিফিকেশন
          if (p == Pr.fajr ? withFajr : withAdhan) {
            nativeItems.add({'id': 2000 + id, 'at': at.millisecondsSinceEpoch, 'title': title, 'body': body, 'raw': p == Pr.fajr ? 'adhan_fajr' : 'adhan'});
            continue;
          }
          try {
            await _np.zonedSchedule(id, title, body, when, details,
                androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime);
          } catch (_) {
            await _np.zonedSchedule(id, title, body, when, details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime);
          }
        }
      }
      if (nativeItems.isNotEmpty) {
        try {
          await _adhanCh.invokeMethod('schedule', {'items': nativeItems});
        } catch (e) {
          // নেটিভ সার্ভিস না পেলে আগের মতো নোটিফিকেশনের শব্দ
          debugPrint('native adhan: $e');
          for (final m in nativeItems) {
            final at = DateTime.fromMillisecondsSinceEpoch(m['at'] as int);
            final fajr = m['raw'] == 'adhan_fajr';
            if ((m['id'] as int) - 2000 >= 60) continue;
            try {
              await _np.zonedSchedule((m['id'] as int) - 2000, '${m['title']}', '${m['body']}', tz.TZDateTime.from(at, tz.UTC),
                  fajr ? fajrDetails : adhanDetails,
                  androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                  uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      debugPrint('schedule: $e');
    }
    scheduleDailyAyah();
  }
}
