import 'package:firebase_core/firebase_core.dart';

/// Firebase Console → Project settings → Your apps → Android app থেকে
/// এই পাঁচটি মান কপি করে বসান। (setup গাইডের ধাপ ২ দেখুন)
/// মান না বসালেও অ্যাপ চলবে, তবে এডমিন প্যানেলের সাথে সংযোগ হবে না।
class FirebaseKeys {
  static const apiKey = 'PASTE_API_KEY';
  static const appId = 'PASTE_APP_ID';
  static const messagingSenderId = 'PASTE_SENDER_ID';
  static const projectId = 'PASTE_PROJECT_ID';
  static const storageBucket = 'PASTE_STORAGE_BUCKET';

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
