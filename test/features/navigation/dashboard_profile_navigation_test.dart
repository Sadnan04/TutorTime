import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';

Future<Widget> createTestApp(
  Widget screen, {
  required String name,
  required String email,
  required String role,
}) async {
  final tutorRepository = InMemoryTutorRepository();

  for (final profile in SeedData.tutorProfiles) {
    tutorRepository.saveTutorProfile(profile);
  }

  final auth = AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: InMemoryStudentRepository(),
    tutorRepository: tutorRepository,
  );

  final registered = await auth.register(
    name: name,
    email: email,
    password: 'password123',
    role: role,
  );

  if (!registered) {
    throw StateError('Could not register test user: ${auth.errorMessage}');
  }

  if (role == 'Tutor') {
    final saved = await auth.saveTutorProfile(
      TutorProfile(
        userId: auth.currentUser!.id,
        subjects: ['Mathematics', 'Physics'],
        biography: 'Experienced tutor.',
        sessionMinutes: 60,
        hourlyRate: 500,
        currency: 'BDT',
      ),
    );

    if (!saved) {
      throw StateError('Could not save test tutor profile: ${auth.errorMessage}');
    }
  }

  final discoveryProvider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
    ),
  );

  return TutorDiscoveryScope(
    notifier: discoveryProvider,
    child: AuthScope(
      notifier: auth,
      child: MaterialApp(home: screen),
    ),
  );
}

void main() {
  testWidgets('Student Profile destination displays Sadnan', (tester) async {
    final app = await createTestApp(
      const StudentDashboardScreen(),
      name: 'Sadnan',
      email: 'student@example.com',
      role: 'Student',
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(find.text('Student'), findsNWidgets(2));
    expect(find.text('Learning profile'), findsOneWidget);
  });

  testWidgets('Tutor Profile destination displays Rayhanul Islam', (
    tester,
  ) async {
    final app = await createTestApp(
      const TutorDashboardScreen(),
      name: 'Rayhanul Islam',
      email: 'tutor@example.com',
      role: 'Tutor',
    );

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Tutor'), findsNWidgets(2));
    expect(find.text('Teaching profile'), findsOneWidget);
  });
}
