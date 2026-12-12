import 'package:firebase_core/firebase_core.dart';

/// Firebase yapılandırma şablonu.
/// Ekip arkadaşları bu dosyayı `lib/firebase_options.dart` adıyla kopyalayıp
/// kendi Firebase proje anahtarlarını (veya proje sahibinden aldıkları değerleri) girmelidir.
/// `lib/firebase_options.dart` güvenlik amacıyla `.gitignore` içindedir.
class DefaultFirebaseOptions {
  static const String apiKey = 'YOUR_FIREBASE_API_KEY';
  static const String appId = 'YOUR_FIREBASE_APP_ID';
  static const String messagingSenderId = 'YOUR_MESSAGING_SENDER_ID';
  static const String projectId = 'YOUR_FIREBASE_PROJECT_ID';
  static const String authDomain = 'YOUR_PROJECT_ID.firebaseapp.com';
  static const String storageBucket = 'YOUR_PROJECT_ID.firebasestorage.app';

  /// Gerçek Firebase anahtarlarının girilip girilmediğini kontrol eder.
  static bool get isConfigured {
    return apiKey.isNotEmpty &&
        !apiKey.startsWith('YOUR_') &&
        appId.isNotEmpty &&
        !appId.startsWith('YOUR_') &&
        projectId.isNotEmpty &&
        !projectId.startsWith('YOUR_');
  }

  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
      authDomain: authDomain,
      storageBucket: storageBucket,
    );
  }
}
