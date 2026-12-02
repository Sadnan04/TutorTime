import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/repositories/auth_repository.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/availability_scope.dart';
import 'package:tutortime/features/availability/presentation/screens/availability_screen.dart';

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
  Future<Widget> createTestWidget({UserRole role = UserRole.tutor}) async {
    final user = SeedData.users.firstWhere((user) => user.role == role);

    final authProvider = AuthProvider(
      authRepository: _TestAuthRepository(user),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );

    await authProvider.initialize();

    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: SeedData.weeklyAvailability,
      initialTimeOffs: SeedData.timeOffs,
    );
    final availabilityProvider = AvailabilityProvider(availabilityRepository);

    return AuthScope(
      notifier: authProvider,
      child: AvailabilityScope(
        notifier: availabilityProvider,
        child: const MaterialApp(home: Scaffold(body: AvailabilityScreen())),
      ),
    );
  }

  testWidgets('displays weekly availability and planned time off sections', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('Planned time off'), findsOneWidget);
    expect(
      find.text('Set your regular teaching hours and planned days off.'),
      findsOneWidget,
    );
  });

  testWidgets('loads seeded availability and planned time off', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Tuesday'), findsOneWidget);
    expect(find.text('Personal leave'), findsOneWidget);
    expect(find.text('No planned time off.'), findsNothing);
  });

  testWidgets('shows locally saved confirmation after saving', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save availability'));
    await tester.tap(find.text('Save availability'));
    await tester.pumpAndSettle();

    expect(find.text('Availability saved locally.'), findsOneWidget);
  });

  testWidgets('cancel displays discarded changes confirmation', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cancel changes'));
    await tester.tap(find.text('Cancel changes'));
    await tester.pump();

    expect(find.text('Unsaved changes discarded.'), findsOneWidget);
  });

  testWidgets('student cannot access tutor availability editor', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget(role: UserRole.student));
    await tester.pumpAndSettle();

    expect(
      find.text('Please sign in with a tutor account to manage availability.'),
      findsOneWidget,
    );
    expect(find.text('Save availability'), findsNothing);
  });
}
