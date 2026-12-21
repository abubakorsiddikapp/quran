import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/bn.dart';
import 'districts.dart';
import 'prefs.dart';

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

  Future<void> scheduleAll() async {
    if (!_notifReady) return;
    try {
      await _np.cancelAll();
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
      for (var d = 0; d < 6; d++) {
        final t = timesFor(now.add(Duration(days: d)));
        for (final p in Pr.values) {
          if (!s.notifyFor(p.name)) continue;
          final at = t.of(p);
          if (!at.isAfter(now)) continue;
          final id = d * 10 + p.index;
          final when = tz.TZDateTime.from(at, tz.UTC);
          final details = p == Pr.fajr ? fajrDetails : adhanDetails;
          final title = '${prNames[p]} নামাজের সময় হয়েছে';
          final body = 'এখন ${bnTime(at)} — $place';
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
    } catch (e) {
      debugPrint('schedule: $e');
    }
  }
}
