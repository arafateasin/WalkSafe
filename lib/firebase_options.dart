import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAEHltK7qkbqYeRur3sNfxJrBAqDPEljTs',
    appId: '1:200338474392:android:b0fd5694f4441cbf3597ed',
    messagingSenderId: '200338474392',
    projectId: 'safewalk-1c21a',
    storageBucket: 'safewalk-1c21a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAEHltK7qkbqYeRur3sNfxJrBAqDPEljTs', // Same API key for iOS
    appId: 'YOUR_IOS_APP_ID', // Add when you create iOS app
    messagingSenderId: '200338474392',
    projectId: 'safewalk-1c21a',
    storageBucket: 'safewalk-1c21a.firebasestorage.app',
    iosBundleId: 'com.example.safewalk',
  );
}
