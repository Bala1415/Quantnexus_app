import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDLL9aaHbu2p4HKZm15ApI173h001lV_h0',
    appId: '1:764152609056:android:36f742628a83f7af5cff45',
    messagingSenderId: '764152609056',
    projectId: 'taskpulse-dev-5db73',
    storageBucket: 'taskpulse-dev-5db73.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDLL9aaHbu2p4HKZm15ApI173h001lV_h0',
    appId: '1:764152609056:ios:e84e1c5c7a61d1f1b19c1b5f5e3d4a2c', // Placeholder - set in console
    messagingSenderId: '764152609056',
    projectId: 'taskpulse-dev-5db73',
    storageBucket: 'taskpulse-dev-5db73.firebasestorage.app',
    iosBundleId: 'com.example.quantnexus',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDLL9aaHbu2p4HKZm15ApI173h001lV_h0',
    appId: '1:764152609056:web:a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6', // Placeholder - set in console
    messagingSenderId: '764152609056',
    projectId: 'taskpulse-dev-5db73',
    storageBucket: 'taskpulse-dev-5db73.firebasestorage.app',
  );
}
