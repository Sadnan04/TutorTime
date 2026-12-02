import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/repositories/auth_repository.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/availability_scope.dart';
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
    expect(find.text('Welcome, Tutor!'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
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
}
