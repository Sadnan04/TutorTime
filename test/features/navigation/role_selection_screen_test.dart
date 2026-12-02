import 'package:flutter_test/flutter_test.dart';

import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';
import 'package:tutortime/features/auth/presentation/screens/login_screen.dart';
import 'package:tutortime/features/auth/presentation/screens/registration_screen.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/main.dart';

TutorTimeApp createTestApp() {
  final tutorRepository = InMemoryTutorRepository();
  final studentRepository = InMemoryStudentRepository();
  final availabilityRepository = InMemoryAvailabilityRepository(
    initialWeeklyAvailability: SeedData.weeklyAvailability,
    initialTimeOffs: SeedData.timeOffs,
  );

  for (final profile in SeedData.tutorProfiles) {
    tutorRepository.saveTutorProfile(profile);
  }
  for (final profile in SeedData.studentProfiles) {
    studentRepository.saveStudentProfile(profile);
  }

  final bookingRepository = InMemoryBookingRepository(
    initialBookings: SeedData.bookings,
    initialEvents: SeedData.bookingEvents,
  );
  final bookingProvider = BookingProvider(
    bookingService: BookingService(
      bookingRepository: bookingRepository,
      availabilityRepository: availabilityRepository,
      tutorRepository: tutorRepository,
      tutorNames: {
        for (final user in SeedData.users)
          if (user.role.name == 'tutor') user.id: user.name,
      },
    ),
    bookingRepository: bookingRepository,
  );

  return TutorTimeApp(
    authProvider: AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: studentRepository,
      tutorRepository: tutorRepository,
    ),
    tutorDiscoveryProvider: TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: tutorRepository,
        users: SeedData.users,
      ),
    ),
    availabilityProvider: AvailabilityProvider(availabilityRepository),
    bookingProvider: bookingProvider,
    slotProvider: SlotProvider(
      availabilityRepository: availabilityRepository,
      tutorRepository: tutorRepository,
      slotGenerationService: SlotGenerationService(),
    ),
  );
}

void main() {
  testWidgets('Welcome screen displays authentication options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestApp());

    expect(find.text('Welcome to TutorTime'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Choose your experience'), findsNothing);
    expect(find.text('Student Dashboard'), findsNothing);
    expect(find.text('Tutor Dashboard'), findsNothing);
  });

  testWidgets('Login button opens the login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestApp());

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
  });

  testWidgets('Create Account button opens registration screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestApp());

    await tester.ensureVisible(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.byType(RegistrationScreen), findsOneWidget);
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('I want to join as'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Tutor'), findsOneWidget);
  });
}
