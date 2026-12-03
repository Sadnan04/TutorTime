import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/auth_repository.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/availability_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/features/availability/presentation/screens/availability_screen.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';

class _TestAuthRepository implements AuthRepository {
  _TestAuthRepository(this.user);

  final AppUser user;

  @override
  Future<AppUser?> getCurrentUser() async => user;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => user;

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async => user;

  @override
  Future<void> signOut() async {}
}

class _SlowFailingAvailabilityRepository
    extends InMemoryAvailabilityRepository {
  _SlowFailingAvailabilityRepository({super.initialWeeklyAvailability});

  int saveCalls = 0;
  bool failOnSave = false;
  Completer<void>? pendingSave;

  @override
  Future<void> saveWeeklyAvailability(WeeklyAvailability availability) async {
    saveCalls++;
    final gate = pendingSave;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
    if (failOnSave) {
      throw StateError('Network error saving availability.');
    }
    return super.saveWeeklyAvailability(availability);
  }
}

void main() {
  Future<Widget> createTestWidget({UserRole role = UserRole.tutor}) async {
    final user = SeedData.users.firstWhere((user) => user.role == role);

    final authProvider = AuthProvider(
      authRepository: _TestAuthRepository(user),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );

    await authProvider.initialize();

    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: SeedData.weeklyAvailability,
      initialTimeOffs: SeedData.timeOffs,
    );
    final availabilityProvider = AvailabilityProvider(availabilityRepository);

    return AuthScope(
      notifier: authProvider,
      child: AvailabilityScope(
        notifier: availabilityProvider,
        child: const MaterialApp(home: Scaffold(body: AvailabilityScreen())),
      ),
    );
  }

  testWidgets('displays weekly availability and planned time off sections', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('Planned time off'), findsOneWidget);
    expect(
      find.text('Set your regular teaching hours and planned days off.'),
      findsOneWidget,
    );
  });

  testWidgets('loads seeded availability and planned time off', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Tuesday'), findsOneWidget);
    expect(find.text('Personal leave'), findsOneWidget);
    expect(find.text('No planned time off.'), findsNothing);
  });

  testWidgets('shows locally saved confirmation after saving', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save availability'));
    await tester.tap(find.text('Save availability'));
    await tester.pumpAndSettle();

    expect(find.text('Availability saved locally.'), findsOneWidget);
  });

  testWidgets('cancel displays discarded changes confirmation', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cancel changes'));
    await tester.tap(find.text('Cancel changes'));
    await tester.pump();

    expect(find.text('Unsaved changes discarded.'), findsOneWidget);
  });

  testWidgets('student cannot access tutor availability editor', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget(role: UserRole.student));
    await tester.pumpAndSettle();

    expect(
      find.text('Please sign in with a tutor account to manage availability.'),
      findsOneWidget,
    );
    expect(find.text('Save availability'), findsNothing);
  });

  testWidgets('persists selected IANA timezone and reverts on cancel', (
    tester,
  ) async {
    final user = SeedData.users.firstWhere((u) => u.role == UserRole.tutor);
    final authProvider = AuthProvider(
      authRepository: _TestAuthRepository(user),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );
    await authProvider.initialize();

    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: SeedData.weeklyAvailability,
      initialTimeOffs: SeedData.timeOffs,
    );
    final availabilityProvider = AvailabilityProvider(availabilityRepository);

    await tester.pumpWidget(
      AuthScope(
        notifier: authProvider,
        child: AvailabilityScope(
          notifier: availabilityProvider,
          child: const MaterialApp(home: Scaffold(body: AvailabilityScreen())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('America/New_York').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save availability'));
    await tester.tap(find.text('Save availability'));
    await tester.pumpAndSettle();

    final saved = await availabilityRepository.getWeeklyAvailability(user.id);
    expect(saved, isNotEmpty);
    expect(
      saved.every((item) => item.timeZoneId == 'America/New_York'),
      isTrue,
    );

    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UTC').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cancel changes'));
    await tester.tap(find.text('Cancel changes'));
    await tester.pumpAndSettle();

    expect(find.text('America/New_York'), findsOneWidget);
  });

  testWidgets(
    'prevents double-submit while saving and shows save errors without clearing editor',
    (tester) async {
      final user = SeedData.users.firstWhere((u) => u.role == UserRole.tutor);
      final authProvider = AuthProvider(
        authRepository: _TestAuthRepository(user),
        studentRepository: InMemoryStudentRepository(),
        tutorRepository: InMemoryTutorRepository(),
      );
      await authProvider.initialize();

      final slowRepo = _SlowFailingAvailabilityRepository(
        initialWeeklyAvailability: SeedData.weeklyAvailability,
      );
      final availabilityProvider = AvailabilityProvider(slowRepo);

      await tester.pumpWidget(
        AuthScope(
          notifier: authProvider,
          child: AvailabilityScope(
            notifier: availabilityProvider,
            child: const MaterialApp(
              home: Scaffold(body: AvailabilityScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      slowRepo.pendingSave = Completer<void>();
      slowRepo.failOnSave = true;

      await tester.ensureVisible(find.text('Save availability'));
      await tester.tap(find.text('Save availability'));
      await tester.pump();

      // Second tap while save is in-flight is ignored (button is disabled).
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(slowRepo.saveCalls, 1);

      slowRepo.pendingSave!.complete();
      await tester.pumpAndSettle();

      expect(
        find.text('Network error saving availability.'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Weekly availability'), findsOneWidget);
    },
  );

  testWidgets(
    'lists conflicting bookings before saving time off and resolves via tutor cancellation',
    (tester) async {
      final user = SeedData.users.firstWhere((u) => u.role == UserRole.tutor);
      final authProvider = AuthProvider(
        authRepository: _TestAuthRepository(user),
        studentRepository: InMemoryStudentRepository(),
        tutorRepository: InMemoryTutorRepository(),
      );
      await authProvider.initialize();

      // Seed a time-off overlapping SeedData booking-001 (2027-01-04 UTC).
      final availabilityRepository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: SeedData.weeklyAvailability,
        initialTimeOffs: [
          TimeOff(
            id: 'time-off-conflict',
            tutorId: user.id,
            startAt: DateTime.utc(2027, 1, 4),
            endAt: DateTime.utc(2027, 1, 5),
            reason: 'Conference',
          ),
        ],
      );
      final bookingRepository = InMemoryBookingRepository(
        initialBookings: SeedData.bookings,
        initialEvents: SeedData.bookingEvents,
      );
      final tutorRepository = InMemoryTutorRepository();
      for (final profile in SeedData.tutorProfiles) {
        await tutorRepository.saveTutorProfile(profile);
      }

      final availabilityProvider = AvailabilityProvider(
        availabilityRepository,
        bookingRepository: bookingRepository,
      );
      final bookingProvider = BookingProvider(
        bookingService: BookingService(
          bookingRepository: bookingRepository,
          availabilityRepository: availabilityRepository,
          tutorRepository: tutorRepository,
          tutorNames: {
            for (final seedUser in SeedData.users)
              if (seedUser.role == UserRole.tutor) seedUser.id: seedUser.name,
          },
        ),
        bookingRepository: bookingRepository,
      );

      await tester.pumpWidget(
        AuthScope(
          notifier: authProvider,
          child: BookingScope(
            notifier: bookingProvider,
            child: AvailabilityScope(
              notifier: availabilityProvider,
              child: const MaterialApp(
                home: Scaffold(body: AvailabilityScreen()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save availability'));
      await tester.tap(find.text('Save availability'));
      await tester.pumpAndSettle();

      expect(find.text('Conflicting active bookings (1)'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Cancel booking'), findsOneWidget);
      expect(
        (await bookingRepository.getBookingById('booking-001'))!.status,
        BookingStatus.upcoming,
      );

      await tester.ensureVisible(find.text('Cancel booking'));
      await tester.tap(find.text('Cancel booking'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, 'Tutor away');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(
        (await bookingRepository.getBookingById('booking-001'))!.status,
        BookingStatus.cancelled,
      );
      expect(find.text('Conflicting active bookings (1)'), findsNothing);

      await tester.ensureVisible(find.text('Save availability'));
      await tester.tap(find.text('Save availability'));
      await tester.pumpAndSettle();

      expect(find.text('Availability saved locally.'), findsOneWidget);
    },
  );
}
