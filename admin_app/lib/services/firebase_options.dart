import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: 'AIzaSyAJgcraD9WFww-Hec9WX3w_gou54JhYutA',
        appId: '1:340699851892:web:002c771170139bdb40b521',
        messagingSenderId: '340699851892',
        projectId: 'b-9e7f8',
        authDomain: 'b-9e7f8.firebaseapp.com',
        storageBucket: 'b-9e7f8.firebasestorage.app',
        measurementId: 'G-Z08DQP0YQ2',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return const FirebaseOptions(
          apiKey: 'AIzaSyDp60Jb2_acIPe5ZEzJypIMUCVU-BBipOE',
          appId: '1:340699851892:android:594657fdaa738daa40b521',
          messagingSenderId: '340699851892',
          projectId: 'b-9e7f8',
          storageBucket: 'b-9e7f8.firebasestorage.app',
        );
      case TargetPlatform.iOS:
        return const FirebaseOptions(
          apiKey: 'AIzaSyCmI7Q7AcEU_lG2ZN0eKNRk5L7paEQXa1c',
          appId: '1:340699851892:ios:2020fad94d8e3f6640b521',
          messagingSenderId: '340699851892',
          projectId: 'b-9e7f8',
          storageBucket: 'b-9e7f8.firebasestorage.app',
          iosBundleId: 'com.ssfkariparambu.tenb',
        );
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }
}
