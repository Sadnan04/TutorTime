import 'package:flutter/material.dart';

import 'core/data/repositories/in_memory_auth_repository.dart';
import 'core/data/repositories/in_memory_availability_repository.dart';
import 'core/data/repositories/in_memory_student_repository.dart';
import 'core/data/repositories/in_memory_tutor_repository.dart';
import 'core/data/seed_data.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/auth_scope.dart';
import 'core/providers/availability_provider.dart';
import 'core/providers/availability_scope.dart';
import 'core/providers/slot_scope.dart';
import 'core/providers/tutor_discovery_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/booking/data/slot_generation_service.dart';
import 'features/booking/slot_provider.dart';
import 'features/navigation/presentation/screens/role_selection_screen.dart';
import 'features/tutor_discovery/data/tutor_discovery_service.dart';
import 'features/tutor_discovery/tutor_discovery_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

  final slotProvider = SlotProvider(
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    slotGenerationService: SlotGenerationService(),
  );

  runApp(
    TutorTimeApp(
      authProvider: authProvider,
      tutorDiscoveryProvider: tutorDiscoveryProvider,
      availabilityProvider: availabilityProvider,
      slotProvider: slotProvider,
    ),
  );
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({
    super.key,
    required this.authProvider,
    required this.tutorDiscoveryProvider,
    required this.availabilityProvider,
    required this.slotProvider,
  });

  final AuthProvider authProvider;
  final TutorDiscoveryProvider tutorDiscoveryProvider;
  final AvailabilityProvider availabilityProvider;
  final SlotProvider slotProvider;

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
    );
  }
}
