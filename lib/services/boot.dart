import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../firebase_options.dart';
import 'push.dart';

/// Firebase চালু করা, ইউজার গণনা ও ব্যবহার-পরিসংখ্যান পাঠানো।
class Boot {
  static bool firebaseOk = false;
  static int buildNumber = 1;
  static String version = '1.0.0';

  static Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      buildNumber = int.tryParse(info.buildNumber) ?? 1;
      version = info.version;
    } catch (_) {}
    if (!FirebaseKeys.isConfigured) return;
    try {
      await Firebase.initializeApp(options: FirebaseKeys.options);
      firebaseOk = true;
      unawaited(_afterInit());
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }

  static Future<void> _afterInit() async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser == null) {
        await auth.signInAnonymously().timeout(const Duration(seconds: 15));
      }
      await _pingUser();
      await PushService.init();
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      await fm.subscribeToTopic('all');
    } catch (e) {
      debugPrint('Boot error: $e');
    }
  }

  static Future<void> _pingUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final ref = FirebaseFirestore.instance.doc('users/$uid');
    final data = <String, dynamic>{
      'platform': 'android',
      'version': version,
      'build': buildNumber,
      'lastActive': FieldValue.serverTimestamp(),
      'opens': FieldValue.increment(1),
    };
    final snap = await ref.get();
    if (!snap.exists) data['createdAt'] = FieldValue.serverTimestamp();
    await ref.set(data, SetOptions(merge: true));
    await track('opens');
  }

  /// ফিচার ব্যবহারের গণনা (এডমিন ড্যাশবোর্ডে দেখা যায়)।
  static Future<void> track(String key) async {
    if (!firebaseOk || FirebaseAuth.instance.currentUser == null) return;
    try {
      final d = DateTime.now();
      final id =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      await FirebaseFirestore.instance
          .doc('stats_daily/$id')
          .set({key: FieldValue.increment(1)}, SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<void> sendFeedback(String message) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    await FirebaseFirestore.instance.collection('feedback').add({
      'message': message,
      'uid': uid,
      'version': version,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
