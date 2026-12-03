import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/firebase/firebase_bootstrap.dart';
import 'package:tutortime/core/firebase/firebase_clients.dart';
import 'package:tutortime/main.dart';

class _FakeFirebaseApp extends Fake implements FirebaseApp {
  _FakeFirebaseApp(this.name);

  @override
  final String name;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirebaseFirestore extends Fake implements FirebaseFirestore {}

void main() {
  testWidgets('createStartupApp returns TutorTimeApp on bootstrap success', (
    WidgetTester tester,
  ) async {
    final fakeApp = _FakeFirebaseApp(defaultFirebaseAppName);
    final fakeClients = FirebaseClients(
      app: fakeApp,
      auth: _FakeFirebaseAuth(),
      firestore: _FakeFirebaseFirestore(),
    );

    final bootstrap = FirebaseBootstrap(
      appsProvider: () => [fakeApp],
      clientsFactory: (_) => fakeClients,
    );

    final widget = await createStartupApp(bootstrap: bootstrap);

    expect(widget, isA<TutorTimeApp>());
    final app = widget as TutorTimeApp;
    expect(app.firebaseClients, same(fakeClients));

    await tester.pumpWidget(app);
    expect(find.text('Welcome to TutorTime'), findsOneWidget);
  });

  testWidgets(
    'createStartupApp surfaces useful error UI and retry on bootstrap failure',
    (WidgetTester tester) async {
      var retryTapped = false;
      final failingBootstrap = FirebaseBootstrap(
        appsProvider: () => const [],
        optionsResolver: () =>
            throw UnsupportedError('Missing Firebase configuration'),
      );

      final widget = await createStartupApp(
        bootstrap: failingBootstrap,
        onRetry: () => retryTapped = true,
      );

      expect(widget, isA<TutorTimeStartupErrorApp>());

      await tester.pumpWidget(widget);

      expect(find.text('Unable to initialize Firebase'), findsOneWidget);
      expect(
        find.textContaining('Missing Firebase configuration'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retryTapped, isTrue);
    },
  );
}
