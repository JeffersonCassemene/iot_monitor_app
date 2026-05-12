import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web is not supported');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDjVWd-9Q8Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6',
    appId: '1:77486759190:android:YOUR_APP_ID',
    messagingSenderId: '77486759190',
    projectId: 'iot-monitor-app-c2d98',
    storageBucket: 'iot-monitor-app-c2d98.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDjVWd-9Q8Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6Z6',
    appId: '1:77486759190:ios:YOUR_APP_ID',
    messagingSenderId: '77486759190',
    projectId: 'iot-monitor-app-c2d98',
    storageBucket: 'iot-monitor-app-c2d98.appspot.com',
    iosBundleId: 'com.example.iotMonitorApp',
  );
}


