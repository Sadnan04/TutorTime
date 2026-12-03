import 'package:flutter/material.dart';

import 'core/data/repositories/in_memory_auth_repository.dart';
import 'core/data/repositories/in_memory_availability_repository.dart';
import 'core/data/repositories/in_memory_booking_repository.dart';
import 'core/data/repositories/in_memory_student_repository.dart';
import 'core/data/repositories/in_memory_tutor_repository.dart';
import 'core/data/seed_data.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/auth_scope.dart';
import 'core/providers/availability_provider.dart';
import 'core/providers/availability_scope.dart';
import 'core/providers/booking_provider.dart';
import 'core/providers/booking_scope.dart';
import 'core/providers/slot_scope.dart';
import 'core/providers/tutor_discovery_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/booking/data/slot_generation_service.dart';
import 'features/booking/domain/booking_service.dart';
import 'features/booking/slot_provider.dart';
import 'features/navigation/presentation/screens/role_selection_screen.dart';
import 'features/tutor_discovery/data/tutor_discovery_service.dart';
import 'features/tutor_discovery/tutor_discovery_provider.dart';

Future<TutorTimeApp> buildLocalTutorTimeApp({
  bool seedInitialUsers = true,
  DateTime Function()? clock,
}) async {
  final tutorRepository = InMemoryTutorRepository();
  final studentRepository = InMemoryStudentRepository();
  final availabilityRepository = InMemoryAvailabilityRepository(
    initialWeeklyAvailability: SeedData.weeklyAvailability,
    initialTimeOffs: SeedData.timeOffs,
  );
  final bookingRepository = InMemoryBookingRepository(
    initialBookings: SeedData.bookings,
    initialEvents: SeedData.bookingEvents,
  );
  final authRepository = InMemoryAuthRepository(
    initialUsers: seedInitialUsers ? SeedData.users : const [],
  );

  for (final profile in SeedData.tutorProfiles) {
    await tutorRepository.saveTutorProfile(profile);
  }

  for (final profile in SeedData.studentProfiles) {
    await studentRepository.saveStudentProfile(profile);
  }

  final authProvider = AuthProvider(
    authRepository: authRepository,
    studentRepository: studentRepository,
    tutorRepository: tutorRepository,
  );

  final tutorDiscoveryProvider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
      usersProvider: () => authRepository.users,
    ),
  );

  final availabilityProvider = AvailabilityProvider(availabilityRepository);
  final slotGenerationService = SlotGenerationService();

  final slotProvider = SlotProvider(
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    slotGenerationService: slotGenerationService,
    bookingRepository: bookingRepository,
  );

  final seedNamesById = {for (final user in SeedData.users) user.id: user.name};

  final bookingService = BookingService(
    bookingRepository: bookingRepository,
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    tutorNames: {
      for (final user in SeedData.users)
        if (user.role.name == 'tutor') user.id: user.name,
    },
    tutorNameResolver: (tutorId) =>
        authRepository.findUserById(tutorId)?.name ?? seedNamesById[tutorId],
    slotGenerationService: slotGenerationService,
    clock: clock,
  );

  final bookingProvider = BookingProvider(
    bookingService: bookingService,
    bookingRepository: bookingRepository,
    userNameResolver: (userId) =>
        authRepository.findUserById(userId)?.name ??
        seedNamesById[userId] ??
        'Unknown user',
  );

  return TutorTimeApp(
    authProvider: authProvider,
    tutorDiscoveryProvider: tutorDiscoveryProvider,
    availabilityProvider: availabilityProvider,
    slotProvider: slotProvider,
    bookingProvider: bookingProvider,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await buildLocalTutorTimeApp());
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({
    super.key,
    required this.authProvider,
    required this.tutorDiscoveryProvider,
    required this.availabilityProvider,
    required this.slotProvider,
    required this.bookingProvider,
  });

  final AuthProvider authProvider;
  final TutorDiscoveryProvider tutorDiscoveryProvider;
  final AvailabilityProvider availabilityProvider;
  final SlotProvider slotProvider;
  final BookingProvider bookingProvider;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      notifier: authProvider,
      child: TutorDiscoveryScope(
        notifier: tutorDiscoveryProvider,
        child: AvailabilityScope(
          notifier: availabilityProvider,
          child: SlotScope(
            notifier: slotProvider,
            child: BookingScope(
              notifier: bookingProvider,
              child: MaterialApp(
                title: 'TutorTime',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: ThemeMode.system,
                home: const RoleSelectionScreen(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
