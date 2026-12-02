import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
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
    expect(find.text('Welcome, Student!'), findsOneWidget);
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
}
