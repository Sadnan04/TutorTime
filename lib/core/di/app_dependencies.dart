import '../../features/booking/data/slot_generation_service.dart';
import '../../features/booking/domain/booking_service.dart';
import '../../features/booking/domain/trusted_booking_gateway.dart';
import '../../features/booking/slot_provider.dart';
import '../../features/tutor_discovery/data/tutor_discovery_service.dart';
import '../../features/tutor_discovery/tutor_discovery_provider.dart';
import '../data/repositories/in_memory_auth_repository.dart';
import '../data/repositories/in_memory_availability_repository.dart';
import '../data/repositories/in_memory_booking_repository.dart';
import '../data/repositories/in_memory_student_repository.dart';
import '../data/repositories/in_memory_tutor_repository.dart';
import '../data/seed_data.dart';
import '../domain/app_user.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/availability_repository.dart';
import '../domain/repositories/booking_repository.dart';
import '../domain/repositories/student_repository.dart';
import '../domain/repositories/tutor_repository.dart';
import '../domain/user_role.dart';
import '../firebase/firebase_clients.dart';
import '../firebase/repositories/firebase_auth_repository.dart';
import '../firebase/repositories/firebase_availability_repository.dart';
import '../firebase/repositories/firebase_booking_repository.dart';
import '../firebase/repositories/firebase_student_repository.dart';
import '../firebase/repositories/firebase_trusted_booking_gateway.dart';
import '../firebase/repositories/firebase_tutor_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/availability_provider.dart';
import '../providers/booking_provider.dart';

/// Centralized container of repository contracts used across the app.
class AppRepositories {
  const AppRepositories({
    required this.auth,
    required this.student,
    required this.tutor,
    required this.availability,
    required this.booking,
  });

  /// Creates Firebase-backed repository adapters using [clients].
  factory AppRepositories.firebase(
    FirebaseClients clients, {
    int queryLimit = 30,
  }) {
    return AppRepositories(
      auth: FirebaseAuthRepository(
        auth: clients.auth,
        firestore: clients.firestore,
      ),
      student: FirebaseStudentRepository(firestore: clients.firestore),
      tutor: FirebaseTutorRepository(
        firestore: clients.firestore,
        queryLimit: queryLimit,
      ),
      availability: FirebaseAvailabilityRepository(
        firestore: clients.firestore,
        queryLimit: queryLimit,
      ),
      booking: FirebaseBookingRepository(
        firestore: clients.firestore,
        queryLimit: queryLimit,
      ),
    );
  }

  /// Creates local in-memory repositories populated with [SeedData].
  static Future<AppRepositories> createLocalSeeded() async {
    final tutorRepository = InMemoryTutorRepository();
    final studentRepository = InMemoryStudentRepository();

    for (final profile in SeedData.tutorProfiles) {
      await tutorRepository.saveTutorProfile(profile);
    }

    for (final profile in SeedData.studentProfiles) {
      await studentRepository.saveStudentProfile(profile);
    }

    return AppRepositories(
      auth: InMemoryAuthRepository(),
      student: studentRepository,
      tutor: tutorRepository,
      availability: InMemoryAvailabilityRepository(
        initialWeeklyAvailability: SeedData.weeklyAvailability,
        initialTimeOffs: SeedData.timeOffs,
      ),
      booking: InMemoryBookingRepository(
        initialBookings: SeedData.bookings,
        initialEvents: SeedData.bookingEvents,
      ),
    );
  }

  final AuthRepository auth;
  final StudentRepository student;
  final TutorRepository tutor;
  final AvailabilityRepository availability;
  final BookingRepository booking;
}

/// Centralized container of feature providers wired from [AppRepositories].
class AppProviders {
  const AppProviders({
    required this.auth,
    required this.tutorDiscovery,
    required this.availability,
    required this.slot,
    required this.booking,
  });

  final AuthProvider auth;
  final TutorDiscoveryProvider tutorDiscovery;
  final AvailabilityProvider availability;
  final SlotProvider slot;
  final BookingProvider booking;
}

/// Single composition root for TutorTime repositories, domain services, and
/// `ChangeNotifier` providers.
class AppDependencies {
  const AppDependencies({
    this.firebaseClients,
    required this.repositories,
    required this.providers,
  });

  /// Builds [AppDependencies] from any [AppRepositories] implementation.
  factory AppDependencies.fromRepositories({
    required AppRepositories repositories,
    FirebaseClients? firebaseClients,
    TrustedBookingGateway? trustedBookingGateway,
    List<AppUser> discoveryUsers = const [],
    Map<String, String> tutorNames = const {},
    SlotGenerationService? slotGenerationService,
    DateTime Function()? bookingClock,
  }) {
    final slots = slotGenerationService ?? SlotGenerationService();

    final authProvider = AuthProvider(
      authRepository: repositories.auth,
      studentRepository: repositories.student,
      tutorRepository: repositories.tutor,
    );

    final tutorRepository = repositories.tutor;
    final tutorDiscoveryProvider = TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: repositories.tutor,
        users: discoveryUsers,
        userLookup: tutorRepository is FirebaseTutorRepository
            ? tutorRepository.getTutorUsersByIds
            : null,
        availabilityRepository: repositories.availability,
        bookingRepository: repositories.booking,
        slotGenerationService: slots,
      ),
    );

    final availabilityProvider = AvailabilityProvider(
      repositories.availability,
      bookingRepository: repositories.booking,
    );

    final slotProvider = SlotProvider(
      availabilityRepository: repositories.availability,
      tutorRepository: repositories.tutor,
      bookingRepository: repositories.booking,
      slotGenerationService: slots,
    );

    final bookingService = BookingService(
      bookingRepository: repositories.booking,
      availabilityRepository: repositories.availability,
      tutorRepository: repositories.tutor,
      tutorNames: tutorNames,
      tutorNameLookup: tutorRepository is FirebaseTutorRepository
          ? (tutorId) async {
              final users = await tutorRepository.getTutorUsersByIds([tutorId]);
              final resolved = users[tutorId]?.name.trim();
              return (resolved == null || resolved.isEmpty)
                  ? 'Unknown user'
                  : resolved;
            }
          : null,
      trustedGateway: trustedBookingGateway,
      slotGenerationService: slots,
      clock: bookingClock,
    );

    final bookingRepo = repositories.booking;
    final initialUserNames = {
      for (final user in discoveryUsers) user.id: user.name,
    };

    final bookingProvider = BookingProvider(
      bookingService: bookingService,
      bookingRepository: bookingRepo,
      clock: bookingClock,
      studentNameLookup: bookingRepo is FirebaseBookingRepository
          ? bookingRepo.getUserNamesByIds
          : null,
      initialStudentNames: initialUserNames,
    );

    authProvider.onSignedOut = () {
      tutorDiscoveryProvider.reset();
      availabilityProvider.reset();
      slotProvider.reset();
      bookingProvider.reset();
    };

    return AppDependencies(
      firebaseClients: firebaseClients,
      repositories: repositories,
      providers: AppProviders(
        auth: authProvider,
        tutorDiscovery: tutorDiscoveryProvider,
        availability: availabilityProvider,
        slot: slotProvider,
        booking: bookingProvider,
      ),
    );
  }

  /// Wires the application with Firebase-backed repositories.
  factory AppDependencies.firebase(
    FirebaseClients clients, {
    int queryLimit = 30,
    TrustedBookingGateway? trustedBookingGateway,
    List<AppUser> discoveryUsers = const [],
    Map<String, String> tutorNames = const {},
    SlotGenerationService? slotGenerationService,
    DateTime Function()? bookingClock,
  }) {
    final repositories = AppRepositories.firebase(
      clients,
      queryLimit: queryLimit,
    );

    const useCloudFunctions = bool.fromEnvironment('USE_CLOUD_FUNCTIONS');
    final resolvedGateway =
        trustedBookingGateway ??
        ((useCloudFunctions || clients.functionsEmulatorOrigin != null)
            ? FirebaseTrustedBookingGateway(
                app: clients.app,
                auth: clients.auth,
                emulatorOrigin: clients.functionsEmulatorOrigin,
              )
            : null);

    return AppDependencies.fromRepositories(
      repositories: repositories,
      firebaseClients: clients,
      trustedBookingGateway: resolvedGateway,
      discoveryUsers: discoveryUsers,
      tutorNames: tutorNames,
      slotGenerationService: slotGenerationService,
      bookingClock: bookingClock,
    );
  }

  /// Wires the application with local seeded in-memory repositories.
  static Future<AppDependencies> local({
    FirebaseClients? firebaseClients,
    SlotGenerationService? slotGenerationService,
    DateTime Function()? bookingClock,
  }) async {
    final repositories = await AppRepositories.createLocalSeeded();
    final tutorNames = {
      for (final user in SeedData.users)
        if (user.role == UserRole.tutor) user.id: user.name,
    };

    return AppDependencies.fromRepositories(
      repositories: repositories,
      firebaseClients: firebaseClients,
      discoveryUsers: SeedData.users,
      tutorNames: tutorNames,
      slotGenerationService: slotGenerationService,
      bookingClock: bookingClock,
    );
  }

  final FirebaseClients? firebaseClients;
  final AppRepositories repositories;
  final AppProviders providers;
}
