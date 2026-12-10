import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for Zirek (زیرەک).
///
/// Replace the placeholder values below by running `flutterfire configure`
/// against your own Firebase project (free Spark plan supports Auth + Firestore).
class DefaultFirebaseOptions {
  static const String _placeholder = 'YOUR_FIREBASE_API_KEY';

  /// Returns true once real Firebase keys have been configured.
  static bool get isConfigured {
    final opts = currentPlatform;
    return opts.apiKey.isNotEmpty &&
        opts.apiKey != _placeholder &&
        !opts.apiKey.startsWith('YOUR_');
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
        return windows;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _placeholder,
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'zirek-student-app',
    authDomain: 'zirek-student-app.firebaseapp.com',
    storageBucket: 'zirek-student-app.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _placeholder,
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'zirek-student-app',
    storageBucket: 'zirek-student-app.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: _placeholder,
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'zirek-student-app',
    storageBucket: 'zirek-student-app.appspot.com',
    iosBundleId: 'com.zirek.zirek',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: _placeholder,
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'zirek-student-app',
    authDomain: 'zirek-student-app.firebaseapp.com',
    storageBucket: 'zirek-student-app.appspot.com',
  );
}
