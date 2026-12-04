import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';

Future<Widget> createTestWidget() async {
  final tutorRepository = InMemoryTutorRepository();

  for (final profile in SeedData.tutorProfiles) {
    await tutorRepository.saveTutorProfile(profile);
  }

  final tutorDiscoveryProvider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
    ),
  );

  final auth = AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: InMemoryStudentRepository(),
    tutorRepository: InMemoryTutorRepository(),
  );

  final registered = await auth.register(
    name: 'Taylor Student',
    email: 'student@example.com',
    password: 'password123',
    role: 'Student',
  );

  if (!registered) {
    throw StateError('Could not register test student: ${auth.errorMessage}');
  }

  return TutorDiscoveryScope(
    notifier: tutorDiscoveryProvider,
    child: AuthScope(
      notifier: auth,
      child: const MaterialApp(home: StudentDashboardScreen()),
    ),
  );
}

void main() {
  testWidgets('Student dashboard starts on Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
    expect(find.text('Student Dashboard'), findsOneWidget);
    expect(find.textContaining('Welcome,'), findsOneWidget);
    expect(find.text('Next session'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);
  });

  testWidgets('Home quick action switches to Find Tutors tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    final findTutorsButton = find.widgetWithText(ElevatedButton, 'Browse Tutors');
    await tester.ensureVisible(findTutorsButton);
    await tester.tap(findTutorsButton);
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 1);
  });

  testWidgets('Selecting Find Tutors changes the selected tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);
    expect(find.text('Find Tutors'), findsOneWidget);
    expect(find.text('Discover tutors'), findsOneWidget);
  });

  testWidgets('Android Back from another tab returns to Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('Home summary displays sample booking statistics and next session', (
    WidgetTester tester,
  ) async {
    final auth = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );
    await auth.register(
      name: 'Taylor Student',
      email: 'stats-student@example.com',
      password: 'password123',
      role: 'Student',
    );
    final studentId = auth.currentUser!.id;
    final now = DateTime.now().toUtc();
    final bookingRepo = InMemoryBookingRepository(
      initialBookings: [
        Booking(
          id: 's-upcoming-1',
          studentId: studentId,
          tutorId: 'tutor-001',
          subject: 'Calculus',
          startAt: now.add(const Duration(hours: 3)),
          endAt: now.add(const Duration(hours: 4)),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Dr. Karim',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
        Booking(
          id: 's-upcoming-2',
          studentId: studentId,
          tutorId: 'tutor-002',
          subject: 'Physics',
          startAt: now.add(const Duration(days: 1)),
          endAt: now.add(const Duration(days: 1, hours: 1)),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Nusrat Jahan',
          hourlyRateSnapshot: 700,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
        Booking(
          id: 's-cancelled',
          studentId: studentId,
          tutorId: 'tutor-001',
          subject: 'Chemistry',
          startAt: now.add(const Duration(days: 2)),
          endAt: now.add(const Duration(days: 2, hours: 1)),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Dr. Karim',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.cancelled,
        ),
      ],
    );
    final bookingProvider = BookingProvider(
      bookingService: BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: InMemoryAvailabilityRepository(),
        tutorRepository: InMemoryTutorRepository(),
        tutorNames: const {'tutor-001': 'Dr. Karim'},
      ),
      bookingRepository: bookingRepo,
    );
    addTearDown(bookingProvider.dispose);

    final tutorDiscoveryProvider = TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: InMemoryTutorRepository(),
        users: SeedData.users,
      ),
    );

    await tester.pumpWidget(
      TutorDiscoveryScope(
        notifier: tutorDiscoveryProvider,
        child: AuthScope(
          notifier: auth,
          child: BookingScope(
            notifier: bookingProvider,
            child: const MaterialApp(home: StudentDashboardScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('You have 2 of 3 upcoming sessions booked.'),
      findsOneWidget,
    );
    expect(find.text('Calculus'), findsOneWidget);
    expect(find.text('Tutor: Dr. Karim'), findsOneWidget);
  });
}
