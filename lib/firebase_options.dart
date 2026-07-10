import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Configurația Firebase pentru proiectul kantogo-12e5c.
/// Web-only deocamdată; la trecerea pe iOS nativ se adaugă platforma
/// în consola Firebase și încă un bloc de opțiuni aici.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError(
      'Platforma nativă nu e configurată încă — adaugă aplicația în consola Firebase.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD19vWa3XJQu7pXQ6EwCAI_La0TLdiO9O8',
    appId: '1:898163733493:web:2afd24fd6da9101c0be6bc',
    messagingSenderId: '898163733493',
    projectId: 'kantogo-12e5c',
    authDomain: 'kantogo-12e5c.firebaseapp.com',
    storageBucket: 'kantogo-12e5c.firebasestorage.app',
  );
}
