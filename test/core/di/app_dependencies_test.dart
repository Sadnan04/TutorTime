import 'dart:async';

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
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/booking_repository.dart';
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

  @override
  FirebaseOptions get options => const FirebaseOptions(
    apiKey: 'test-key',
    appId: '1:000:android:test',
    messagingSenderId: '000',
    projectId: 'tutortime-dev-1234',
  );
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {}

class _FakeFirebaseFirestore extends Fake implements FirebaseFirestore {}

class _TrackingBookingRepository implements BookingRepository {
  StreamController<List<Booking>>? studentController;
  StreamController<List<Booking>>? tutorController;

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) {
    studentController = StreamController<List<Booking>>();
    return studentController!.stream;
  }

  @override
  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  }) {
    tutorController = StreamController<List<Booking>>();
    return tutorController!.stream;
  }

  @override
  Future<Booking?> getBookingById(String bookingId) async => null;

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) async =>
      const [];

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) async => const [];

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) async =>
      const [];

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) async => const [];

  @override
  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  }) async {}
}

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

        final emulatorClients = FirebaseClients(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(),
          firestore: _FakeFirebaseFirestore(),
          functionsEmulatorOrigin: 'http://10.0.2.2:5001',
        );
        final emulatorDeps = AppDependencies.firebase(emulatorClients);
        expect(
          emulatorDeps.firebaseClients?.functionsEmulatorOrigin,
          'http://10.0.2.2:5001',
        );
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

    test(
      'signOut cancels active booking stream subscriptions and clears state',
      () async {
        final trackingRepo = _TrackingBookingRepository();
        final dependencies = AppDependencies.fromRepositories(
          repositories: AppRepositories(
            auth: InMemoryAuthRepository(),
            student: InMemoryStudentRepository(),
            tutor: InMemoryTutorRepository(),
            availability: InMemoryAvailabilityRepository(),
            booking: trackingRepo,
          ),
        );
        addTearDown(() async {
          dependencies.providers.booking.dispose();
          await trackingRepo.studentController?.close();
          await trackingRepo.tutorController?.close();
        });

        final sampleBooking = Booking(
          id: 'b-stream-1',
          studentId: 'student-1',
          tutorId: 'tutor-1',
          subject: 'Calculus',
          startAt: DateTime.utc(2026, 12, 4, 10),
          endAt: DateTime.utc(2026, 12, 4, 11),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Tutor One',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        );

        dependencies.providers.booking.watchStudentBookings('student-1');
        dependencies.providers.booking.watchTutorBookings(
          'tutor-1',
          rangeStart: DateTime.utc(2026, 12, 4),
          rangeEnd: DateTime.utc(2026, 12, 5),
        );

        trackingRepo.studentController!.add([sampleBooking]);
        trackingRepo.tutorController!.add([sampleBooking]);
        await Future<void>.delayed(Duration.zero);

        expect(trackingRepo.studentController!.hasListener, isTrue);
        expect(trackingRepo.tutorController!.hasListener, isTrue);
        expect(dependencies.providers.booking.studentBookings, hasLength(1));
        expect(dependencies.providers.booking.tutorBookings, hasLength(1));

        await dependencies.providers.auth.signOut();
        await Future<void>.delayed(Duration.zero);

        expect(trackingRepo.studentController!.hasListener, isFalse);
        expect(trackingRepo.tutorController!.hasListener, isFalse);
        expect(dependencies.providers.booking.studentBookings, isEmpty);
        expect(dependencies.providers.booking.tutorBookings, isEmpty);
      },
    );
  });
}
