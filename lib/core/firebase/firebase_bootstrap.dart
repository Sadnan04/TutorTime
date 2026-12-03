import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import 'firebase_clients.dart';

typedef FirebaseAppInitializer = Future<FirebaseApp> Function({
  String? name,
  FirebaseOptions? options,
});
typedef FirebaseAppsProvider = List<FirebaseApp> Function();
typedef FirebaseOptionsResolver = FirebaseOptions Function();
typedef FirebaseClientsFactory = FirebaseClients Function(FirebaseApp app);

/// Error thrown when Firebase initialization fails at application startup.
class FirebaseInitializationException implements Exception {
  const FirebaseInitializationException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'FirebaseInitializationException: $message';
}

/// Coordinates testable Firebase startup initialization and client creation.
class FirebaseBootstrap {
  FirebaseBootstrap({
    FirebaseAppInitializer? initializeApp,
    FirebaseAppsProvider? appsProvider,
    FirebaseOptionsResolver? optionsResolver,
    FirebaseClientsFactory? clientsFactory,
  }) : _initializeApp = initializeApp ?? Firebase.initializeApp,
       _appsProvider = appsProvider ?? (() => Firebase.apps),
       _optionsResolver =
           optionsResolver ?? (() => DefaultFirebaseOptions.currentPlatform),
       _clientsFactory = clientsFactory ?? FirebaseClients.fromApp;

  final FirebaseAppInitializer _initializeApp;
  final FirebaseAppsProvider _appsProvider;
  final FirebaseOptionsResolver _optionsResolver;
  final FirebaseClientsFactory _clientsFactory;

  /// Initializes the default Firebase app if needed and returns SDK clients.
  Future<FirebaseClients> initialize() async {
    try {
      final existingDefault = _findDefaultApp();
      final app =
          existingDefault ?? await _initializeApp(options: _optionsResolver());
      return _clientsFactory(app);
    } on FirebaseInitializationException {
      rethrow;
    } on UnsupportedError catch (error) {
      throw FirebaseInitializationException(
        'Firebase is not configured for this platform: '
        '${error.message ?? error}',
        cause: error,
      );
    } on FirebaseException catch (error) {
      if (error.code == 'duplicate-app') {
        final existingDefault = _findDefaultApp();
        if (existingDefault != null) {
          return _clientsFactory(existingDefault);
        }
      }
      final detail = error.message?.trim();
      throw FirebaseInitializationException(
        detail != null && detail.isNotEmpty
            ? 'Firebase initialization failed: $detail'
            : 'Firebase initialization failed (${error.code}).',
        cause: error,
      );
    } catch (error) {
      throw FirebaseInitializationException(
        'Unable to initialize Firebase services. '
        'Please check your configuration and try again.',
        cause: error,
      );
    }
  }

  FirebaseApp? _findDefaultApp() {
    for (final app in _appsProvider()) {
      if (app.name == defaultFirebaseAppName) {
        return app;
      }
    }
    return null;
  }
}
