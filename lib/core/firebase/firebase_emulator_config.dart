import 'package:flutter/foundation.dart';

/// Configuration for connecting FlutterFire SDKs and Cloud Functions callables
/// to the local Firebase Emulator Suite (compatible with the Spark plan).
@immutable
class FirebaseEmulatorConfig {
  const FirebaseEmulatorConfig({
    required this.enabled,
    this.host = '',
    this.authPort = 9099,
    this.firestorePort = 8080,
    this.functionsPort = 5001,
  });

  factory FirebaseEmulatorConfig.fromEnvironment() {
    return const FirebaseEmulatorConfig(
      enabled: bool.fromEnvironment('USE_FIREBASE_EMULATORS'),
      host: String.fromEnvironment('FIREBASE_EMULATOR_HOST'),
      authPort: int.fromEnvironment('AUTH_EMULATOR_PORT', defaultValue: 9099),
      firestorePort: int.fromEnvironment(
        'FIRESTORE_EMULATOR_PORT',
        defaultValue: 8080,
      ),
      functionsPort: int.fromEnvironment(
        'FUNCTIONS_EMULATOR_PORT',
        defaultValue: 5001,
      ),
    );
  }

  final bool enabled;
  final String host;
  final int authPort;
  final int firestorePort;
  final int functionsPort;

  /// Resolves the emulator host address for [platform], defaulting to
  /// `10.0.2.2` for Android emulators and `127.0.0.1` elsewhere.
  String resolveHost({TargetPlatform? platform, bool isWeb = kIsWeb}) {
    final trimmed = host.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final effectivePlatform = platform ?? defaultTargetPlatform;
    if (!isWeb && effectivePlatform == TargetPlatform.android) {
      return '10.0.2.2';
    }
    return '127.0.0.1';
  }

  String? functionsOrigin({TargetPlatform? platform, bool isWeb = kIsWeb}) {
    if (!enabled) {
      return null;
    }
    return 'http://${resolveHost(platform: platform, isWeb: isWeb)}:$functionsPort';
  }
}
