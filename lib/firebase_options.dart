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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB4H-Ko8A4sXGsJx5KixYN5E8jdxkhBotw',
    appId: '1:167884960728:web:731fc465597350e81db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    authDomain: 'abaacademy-e458f.firebaseapp.com',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
    measurementId: 'G-XQENQFE9QC',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAca_TVscjbq7XBBDS4wZ8eMnX5Z2MpMo8',
    appId: '1:167884960728:android:086ceccd723940e71db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC0lz0Xj4NdwkgUTjx6pD0H8EY2VbHJ3Qo',
    appId: '1:167884960728:ios:87993c615e5be8f31db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
    iosBundleId: 'com.example.abaAcademy',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyC0lz0Xj4NdwkgUTjx6pD0H8EY2VbHJ3Qo',
    appId: '1:167884960728:ios:87993c615e5be8f31db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
    iosBundleId: 'com.example.abaAcademy',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyB4H-Ko8A4sXGsJx5KixYN5E8jdxkhBotw',
    appId: '1:167884960728:web:967ab5ea3b37940d1db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    authDomain: 'abaacademy-e458f.firebaseapp.com',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
    measurementId: 'G-E4KY3KQQZ4',
  );
  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyB4H-Ko8A4sXGsJx5KixYN5E8jdxkhBotw',
    appId: '1:167884960728:web:731fc465597350e81db8ad',
    messagingSenderId: '167884960728',
    projectId: 'abaacademy-e458f',
    authDomain: 'abaacademy-e458f.firebaseapp.com',
    storageBucket: 'abaacademy-e458f.firebasestorage.app',
  );
}
