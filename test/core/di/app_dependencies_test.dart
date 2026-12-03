import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/di/app_dependencies.dart';
import 'package:tutortime/core/firebase/firebase_clients.dart';
import 'package:tutortime/core/firebase/repositories/firebase_auth_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_availability_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_booking_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_student_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_tutor_repository.dart';
import 'package:tutortime/main.dart';

class _FakeFirebaseApp extends Fake implements FirebaseApp {
  @override
  String get name => defaultFirebaseAppName;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirebaseFirestore extends Fake implements FirebaseFirestore {}

void main() {
  group('AppDependencies', () {
    test(
      'firebase factory wires all Firebase repository adapters and providers',
      () {
        final clients = FirebaseClients(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(),
          firestore: _FakeFirebaseFirestore(),
        );

        final dependencies = AppDependencies.firebase(clients);

        expect(dependencies.firebaseClients, same(clients));
        expect(dependencies.repositories.auth, isA<FirebaseAuthRepository>());
        expect(
          dependencies.repositories.student,
          isA<FirebaseStudentRepository>(),
        );
        expect(dependencies.repositories.tutor, isA<FirebaseTutorRepository>());
        expect(
          dependencies.repositories.availability,
          isA<FirebaseAvailabilityRepository>(),
        );
        expect(
          dependencies.repositories.booking,
          isA<FirebaseBookingRepository>(),
        );

        final app = buildFirebaseTutorTimeApp(firebaseClients: clients);
        expect(app, isA<TutorTimeApp>());
        expect(app.firebaseClients, same(clients));
      },
    );

    test(
      'local factory wires seeded in-memory repositories and providers',
      () async {
        final dependencies = await AppDependencies.local();

        expect(dependencies.firebaseClients, isNull);
        expect(dependencies.repositories.auth, isA<InMemoryAuthRepository>());
        expect(
          dependencies.repositories.student,
          isA<InMemoryStudentRepository>(),
        );
        expect(dependencies.repositories.tutor, isA<InMemoryTutorRepository>());
        expect(
          dependencies.repositories.availability,
          isA<InMemoryAvailabilityRepository>(),
        );
        expect(
          dependencies.repositories.booking,
          isA<InMemoryBookingRepository>(),
        );

        await dependencies.providers.tutorDiscovery.loadTutors();
        expect(dependencies.providers.tutorDiscovery.tutors, isNotEmpty);

        await dependencies.providers.availability.loadAvailability('tutor-001');
        expect(
          dependencies.providers.availability.weeklyAvailability,
          isNotEmpty,
        );

        await dependencies.providers.slot.generateSlots(
          tutorId: 'tutor-001',
          now: DateTime.utc(2027, 1, 1),
        );
        expect(dependencies.providers.slot.slots, isNotEmpty);

        await dependencies.providers.auth.signOut();
        expect(dependencies.providers.tutorDiscovery.tutors, isEmpty);
        expect(dependencies.providers.availability.weeklyAvailability, isEmpty);
        expect(dependencies.providers.slot.slots, isEmpty);

        final app = await buildLocalTutorTimeApp();
        expect(app, isA<TutorTimeApp>());
      },
    );
  });
}
