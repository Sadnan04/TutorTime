import 'package:flutter/material.dart';

import 'core/data/repositories/in_memory_auth_repository.dart';
import 'core/data/repositories/in_memory_availability_repository.dart';
import 'core/data/repositories/in_memory_booking_repository.dart';
import 'core/data/repositories/in_memory_student_repository.dart';
import 'core/data/repositories/in_memory_tutor_repository.dart';
import 'core/data/seed_data.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/firebase/firebase_clients.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/auth_scope.dart';
import 'core/providers/availability_provider.dart';
import 'core/providers/availability_scope.dart';
import 'core/providers/booking_provider.dart';
import 'core/providers/booking_scope.dart';
import 'core/providers/slot_scope.dart';
import 'core/providers/tutor_discovery_scope.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_error_state.dart';
import 'features/booking/data/slot_generation_service.dart';
import 'features/booking/domain/booking_service.dart';
import 'features/booking/slot_provider.dart';
import 'features/navigation/presentation/screens/role_selection_screen.dart';
import 'features/tutor_discovery/data/tutor_discovery_service.dart';
import 'features/tutor_discovery/tutor_discovery_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _launchApp();
}

Future<void> _launchApp() async {
  final app = await createStartupApp(onRetry: _launchApp);
  runApp(app);
}

/// Initializes Firebase and constructs the root widget, surfacing startup
/// failures cleanly instead of terminating silently.
Future<Widget> createStartupApp({
  FirebaseBootstrap? bootstrap,
  VoidCallback? onRetry,
}) async {
  try {
    final clients = await (bootstrap ?? FirebaseBootstrap()).initialize();
    return await buildLocalTutorTimeApp(firebaseClients: clients);
  } on FirebaseInitializationException catch (error) {
    return TutorTimeStartupErrorApp(message: error.message, onRetry: onRetry);
  } catch (_) {
    return TutorTimeStartupErrorApp(
      message:
          'Unable to start TutorTime due to a Firebase initialization error.',
      onRetry: onRetry,
    );
  }
}

/// Builds the TutorTime application wired with local repositories while
/// carrying initialized [firebaseClients] for subsequent Firebase integration.
Future<TutorTimeApp> buildLocalTutorTimeApp({
  FirebaseClients? firebaseClients,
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

  for (final profile in SeedData.tutorProfiles) {
    await tutorRepository.saveTutorProfile(profile);
  }

  for (final profile in SeedData.studentProfiles) {
    await studentRepository.saveStudentProfile(profile);
  }

  final authProvider = AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: studentRepository,
    tutorRepository: tutorRepository,
  );

  final tutorDiscoveryProvider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
    ),
  );

  final availabilityProvider = AvailabilityProvider(availabilityRepository);
  final slotGenerationService = SlotGenerationService();

  final slotProvider = SlotProvider(
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    slotGenerationService: slotGenerationService,
  );

  final bookingService = BookingService(
    bookingRepository: bookingRepository,
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    tutorNames: {
      for (final user in SeedData.users)
        if (user.role.name == 'tutor') user.id: user.name,
    },
    slotGenerationService: slotGenerationService,
  );

  final bookingProvider = BookingProvider(
    bookingService: bookingService,
    bookingRepository: bookingRepository,
  );

  return TutorTimeApp(
    firebaseClients: firebaseClients,
    authProvider: authProvider,
    tutorDiscoveryProvider: tutorDiscoveryProvider,
    availabilityProvider: availabilityProvider,
    slotProvider: slotProvider,
    bookingProvider: bookingProvider,
  );
}

class TutorTimeStartupErrorApp extends StatelessWidget {
  const TutorTimeStartupErrorApp({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TutorTime',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: SafeArea(
          child: AppErrorState(
            title: 'Unable to initialize Firebase',
            message: message,
            onRetry: onRetry,
            retryLabel: 'Retry',
          ),
        ),
      ),
    );
  }
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({
    super.key,
    this.firebaseClients,
    required this.authProvider,
    required this.tutorDiscoveryProvider,
    required this.availabilityProvider,
    required this.slotProvider,
    required this.bookingProvider,
  });

  final FirebaseClients? firebaseClients;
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
