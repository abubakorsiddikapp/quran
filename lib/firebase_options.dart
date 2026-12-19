import 'package:firebase_core/firebase_core.dart';

/// Firebase Console → Project settings → Your apps → Android app থেকে
/// এই পাঁচটি মান কপি করে বসান। (setup গাইডের ধাপ ২ দেখুন)
/// মান না বসালেও অ্যাপ চলবে, তবে এডমিন প্যানেলের সাথে সংযোগ হবে না।
class FirebaseKeys {
  static const apiKey = 'AIzaSyDLLZWjhcrdxqA22s5R9YY_cUFg-wo_1qY';
  static const appId = '1:82651588508:android:1d26754f1e3247dbd74a59';
  static const messagingSenderId = '82651588508';
  static const projectId = 'quran-app-26522';
  static const storageBucket = 'quran-app-26522.firebasestorage.app';

  static bool get isConfigured =>
      !apiKey.startsWith('PASTE_') && !projectId.startsWith('PASTE_');

  static FirebaseOptions get options => const FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        storageBucket: storageBucket,
      );
}
