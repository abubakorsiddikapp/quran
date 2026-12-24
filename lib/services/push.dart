import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// অ্যাডমিন প্যানেলের পুশ নোটিফিকেশন: অ্যাপ বন্ধ/ব্যাকগ্রাউন্ডে থাকলে সিস্টেম নিজেই দেখায়;
/// অ্যাপ খোলা থাকলে (ফোরগ্রাউন্ডে) সিস্টেম দেখায় না, তাই এখানে নিজে নোটিফিকেশন বানানো হয়।
class PushService {
  static final _np = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const channel = AndroidNotificationChannel(
    'notices',
    'নোটিশ ও ঘোষণা',
    description: 'অ্যাপের নতুন নোটিশ ও ঘোষণা',
    importance: Importance.high,
  );

  static Future<void> init() async {
    if (_ready) return;
    try {
      await _np.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      final a = _np.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await a?.createNotificationChannel(channel);
      _ready = true;
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        _np.show(
          m.hashCode & 0x7fffffff,
          n.title,
          n.body,
          NotificationDetails(
            android: AndroidNotificationDetails(channel.id, channel.name, channelDescription: channel.description, importance: Importance.high, priority: Priority.high, styleInformation: BigTextStyleInformation(n.body ?? '')),
          ),
        );
      });
    } catch (e) {
      debugPrint('Push init failed: $e');
    }
  }
}
