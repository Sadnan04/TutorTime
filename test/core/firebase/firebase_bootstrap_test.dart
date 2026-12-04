import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/firebase/firebase_bootstrap.dart';
import 'package:tutortime/core/firebase/firebase_clients.dart';
import 'package:tutortime/core/firebase/firebase_emulator_config.dart';

class _FakeFirebaseApp extends Fake implements FirebaseApp {
  _FakeFirebaseApp(this.name);

  @override
  final String name;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirebaseFirestore extends Fake implements FirebaseFirestore {}

const _testOptions = FirebaseOptions(
  apiKey: 'test-api-key',
  appId: '1:000:android:test',
  messagingSenderId: '000',
  projectId: 'tutortime-test',
);

FirebaseClients _fakeClients(FirebaseApp app) {
  return FirebaseClients(
    app: app,
    auth: _FakeFirebaseAuth(),
    firestore: _FakeFirebaseFirestore(),
  );
}

void main() {
  group('FirebaseBootstrap', () {
    test(
      'initializes default app with resolved options when none exists',
      () async {
        final createdApp = _FakeFirebaseApp(defaultFirebaseAppName);
        FirebaseOptions? passedOptions;
        var initializeCalls = 0;

        final bootstrap = FirebaseBootstrap(
          appsProvider: () => const [],
          optionsResolver: () => _testOptions,
          initializeApp: ({String? name, FirebaseOptions? options}) async {
            initializeCalls++;
            passedOptions = options;
            return createdApp;
          },
          clientsFactory: _fakeClients,
        );

        final clients = await bootstrap.initialize();

        expect(initializeCalls, 1);
        expect(passedOptions, _testOptions);
        expect(clients.app, same(createdApp));
        expect(clients.auth, isA<_FakeFirebaseAuth>());
        expect(clients.firestore, isA<_FakeFirebaseFirestore>());
      },
    );

    test(
      'reuses existing default FirebaseApp without re-initializing',
      () async {
        final existingDefault = _FakeFirebaseApp(defaultFirebaseAppName);
        var initializeCalls = 0;

        final bootstrap = FirebaseBootstrap(
          appsProvider: () => [_FakeFirebaseApp('secondary'), existingDefault],
          optionsResolver: () => _testOptions,
          initializeApp: ({String? name, FirebaseOptions? options}) async {
            initializeCalls++;
            return existingDefault;
          },
          clientsFactory: _fakeClients,
        );

        final clients = await bootstrap.initialize();

        expect(initializeCalls, 0);
        expect(clients.app, same(existingDefault));
      },
    );

    test(
      'recovers from duplicate-app when default app becomes available',
      () async {
        final existingDefault = _FakeFirebaseApp(defaultFirebaseAppName);
        var listCalls = 0;

        final bootstrap = FirebaseBootstrap(
          appsProvider: () {
            listCalls++;
            return listCalls == 1 ? const [] : [existingDefault];
          },
          optionsResolver: () => _testOptions,
          initializeApp: ({String? name, FirebaseOptions? options}) async {
            throw FirebaseException(
              plugin: 'core',
              code: 'duplicate-app',
              message: 'App already exists',
            );
          },
          clientsFactory: _fakeClients,
        );

        final clients = await bootstrap.initialize();

        expect(clients.app, same(existingDefault));
      },
    );

    test('wraps UnsupportedError in FirebaseInitializationException', () async {
      final bootstrap = FirebaseBootstrap(
        appsProvider: () => const [],
        optionsResolver: () => throw UnsupportedError('Unsupported web target'),
        clientsFactory: _fakeClients,
      );

      await expectLater(
        bootstrap.initialize(),
        throwsA(
          isA<FirebaseInitializationException>().having(
            (e) => e.message,
            'message',
            contains('Unsupported web target'),
          ),
        ),
      );
    });

    test('wraps FirebaseException and generic errors cleanly', () async {
      final firebaseFailing = FirebaseBootstrap(
        appsProvider: () => const [],
        optionsResolver: () => _testOptions,
        initializeApp: ({String? name, FirebaseOptions? options}) async {
          throw FirebaseException(
            plugin: 'core',
            code: 'invalid-app-credential',
            message: 'Invalid config',
          );
        },
        clientsFactory: _fakeClients,
      );

      await expectLater(
        firebaseFailing.initialize(),
        throwsA(
          isA<FirebaseInitializationException>().having(
            (e) => e.message,
            'message',
            contains('Invalid config'),
          ),
        ),
      );

      final genericFailing = FirebaseBootstrap(
        appsProvider: () => const [],
        optionsResolver: () => _testOptions,
        initializeApp: ({String? name, FirebaseOptions? options}) async {
          throw StateError('boom');
        },
        clientsFactory: _fakeClients,
      );

      await expectLater(
        genericFailing.initialize(),
        throwsA(isA<FirebaseInitializationException>()),
      );
    });

    test('connects Auth, Firestore, and Cloud Functions to local emulators when enabled', () async {
      final createdApp = _FakeFirebaseApp(defaultFirebaseAppName);
      var connectorCalls = 0;

      const config = FirebaseEmulatorConfig(
        enabled: true,
        authPort: 9099,
        firestorePort: 8080,
        functionsPort: 5001,
      );
      expect(
        config.resolveHost(platform: TargetPlatform.android, isWeb: false),
        '10.0.2.2',
      );
      expect(
        config.resolveHost(platform: TargetPlatform.iOS, isWeb: false),
        '127.0.0.1',
      );
      expect(
        const FirebaseEmulatorConfig(
          enabled: true,
          host: '192.168.1.50',
        ).functionsOrigin(platform: TargetPlatform.android, isWeb: false),
        'http://192.168.1.50:5001',
      );

      final bootstrap = FirebaseBootstrap(
        appsProvider: () => const [],
        optionsResolver: () => _testOptions,
        initializeApp: ({String? name, FirebaseOptions? options}) async =>
            createdApp,
        clientsFactory: _fakeClients,
        emulatorConfig: config,
        emulatorConnector: (clients, resolvedConfig) async {
          connectorCalls++;
        },
      );

      final clients = await bootstrap.initialize();
      expect(connectorCalls, 1);
      expect(clients.functionsEmulatorOrigin, isNotNull);
    });

    test(
      'connects Auth, Firestore, and Cloud Functions to local emulators when enabled',
      () async {
        final createdApp = _FakeFirebaseApp(defaultFirebaseAppName);
        var connectorCalls = 0;

        const config = FirebaseEmulatorConfig(
          enabled: true,
          authPort: 9099,
          firestorePort: 8080,
          functionsPort: 5001,
        );
        expect(
          config.resolveHost(platform: TargetPlatform.android, isWeb: false),
          '10.0.2.2',
        );
        expect(
          config.resolveHost(platform: TargetPlatform.iOS, isWeb: false),
          '127.0.0.1',
        );
        expect(
          const FirebaseEmulatorConfig(
            enabled: true,
            host: '192.168.1.50',
          ).functionsOrigin(platform: TargetPlatform.android, isWeb: false),
          'http://192.168.1.50:5001',
        );

        final bootstrap = FirebaseBootstrap(
          appsProvider: () => const [],
          optionsResolver: () => _testOptions,
          initializeApp: ({String? name, FirebaseOptions? options}) async =>
              createdApp,
          clientsFactory: _fakeClients,
          emulatorConfig: config,
          emulatorConnector: (clients, resolvedConfig) async {
            connectorCalls++;
          },
        );

        final clients = await bootstrap.initialize();
        expect(connectorCalls, 1);
        expect(clients.functionsEmulatorOrigin, isNotNull);
      },
    );
  });
}
