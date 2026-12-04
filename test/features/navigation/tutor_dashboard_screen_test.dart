import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/auth_repository.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/availability_scope.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';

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

void main() {
  Future<Widget> createTestWidget() async {
    final tutor = SeedData.users.firstWhere((user) => user.id == 'tutor-001');

    final authProvider = AuthProvider(
      authRepository: _TestAuthRepository(tutor),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );
    await authProvider.initialize();

    final availabilityProvider = AvailabilityProvider(
      InMemoryAvailabilityRepository(
        initialWeeklyAvailability: SeedData.weeklyAvailability,
        initialTimeOffs: SeedData.timeOffs,
      ),
    );

    return AuthScope(
      notifier: authProvider,
      child: AvailabilityScope(
        notifier: availabilityProvider,
        child: const MaterialApp(home: TutorDashboardScreen()),
      ),
    );
  }

  testWidgets('Tutor dashboard displays its four destinations', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());

    expect(find.text('Tutor Dashboard'), findsOneWidget);
    expect(find.textContaining('Welcome,'), findsOneWidget);
    expect(find.text('Next session'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
  });

  testWidgets('Home quick action switches to Schedule tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    final openScheduleButton = find.widgetWithText(
      ElevatedButton,
      'Open Schedule',
    );
    await tester.ensureVisible(openScheduleButton);
    await tester.tap(openScheduleButton);
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 1);
  });

  testWidgets('Tutor can select Schedule', (WidgetTester tester) async {
    await tester.pumpWidget(await createTestWidget());

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);
    expect(find.text('Tutor Schedule'), findsOneWidget);
  });

  testWidgets('Tutor can select Availability', (WidgetTester tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);
    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('Planned time off'), findsOneWidget);
  });

  testWidgets('Home summary displays sample booking statistics and next session', (
    WidgetTester tester,
  ) async {
    final tutor = SeedData.users.firstWhere((user) => user.id == 'tutor-001');
    final authProvider = AuthProvider(
      authRepository: _TestAuthRepository(tutor),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );
    await authProvider.initialize();

    final availabilityProvider = AvailabilityProvider(
      InMemoryAvailabilityRepository(
        initialWeeklyAvailability: SeedData.weeklyAvailability,
        initialTimeOffs: SeedData.timeOffs,
      ),
    );

    final today = DateUtils.dateOnly(DateTime.now());
    final bookingRepo = InMemoryBookingRepository(
      initialBookings: [
        Booking(
          id: 't-completed-1',
          studentId: 'student-1',
          tutorId: tutor.id,
          subject: 'Algebra',
          startAt: today.add(const Duration(hours: 1)).toUtc(),
          endAt: today.add(const Duration(hours: 2)).toUtc(),
          sessionMinutes: 60,
          tutorNameSnapshot: tutor.name,
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.completed,
        ),
        Booking(
          id: 't-completed-2',
          studentId: 'student-2',
          tutorId: tutor.id,
          subject: 'Geometry',
          startAt: today.add(const Duration(hours: 3)).toUtc(),
          endAt: today.add(const Duration(hours: 4)).toUtc(),
          sessionMinutes: 60,
          tutorNameSnapshot: tutor.name,
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.completed,
        ),
        Booking(
          id: 't-upcoming-1',
          studentId: 'student-1',
          tutorId: tutor.id,
          subject: 'Linear Algebra',
          startAt: today.add(const Duration(hours: 18)).toUtc(),
          endAt: today.add(const Duration(hours: 19)).toUtc(),
          sessionMinutes: 60,
          tutorNameSnapshot: tutor.name,
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
      ],
    );
    final bookingProvider = BookingProvider(
      bookingService: BookingService(
        bookingRepository: bookingRepo,
        availabilityRepository: InMemoryAvailabilityRepository(),
        tutorRepository: InMemoryTutorRepository(),
        tutorNames: {tutor.id: tutor.name},
      ),
      bookingRepository: bookingRepo,
      initialStudentNames: const {
        'student-1': 'Alice Student',
        'student-2': 'Bob Student',
      },
    );
    addTearDown(bookingProvider.dispose);

    await tester.pumpWidget(
      AuthScope(
        notifier: authProvider,
        child: AvailabilityScope(
          notifier: availabilityProvider,
          child: BookingScope(
            notifier: bookingProvider,
            child: const MaterialApp(home: TutorDashboardScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 upcoming session(s) • 2 completed.'), findsOneWidget);
    expect(find.text('Linear Algebra'), findsOneWidget);
    expect(find.text('Student: Alice Student'), findsOneWidget);
  });
}
