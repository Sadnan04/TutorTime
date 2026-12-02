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
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('TutorTime displays the welcome screen', (
    WidgetTester tester,
  ) async {
    final tutorRepository = InMemoryTutorRepository();
    final studentRepository = InMemoryStudentRepository();
    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: SeedData.weeklyAvailability,
      initialTimeOffs: SeedData.timeOffs,
    );

    for (final profile in SeedData.tutorProfiles) {
      await tutorRepository.saveTutorProfile(profile);
    }
    for (final profile in SeedData.studentProfiles) {
      await studentRepository.saveStudentProfile(profile);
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

    final app = TutorTimeApp(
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

    await tester.pumpWidget(app);

    expect(find.text('TutorTime'), findsOneWidget);
    expect(find.text('Welcome to TutorTime'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Continue as Student'), findsNothing);
    expect(find.text('Continue as Tutor'), findsNothing);
  });
}
