import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/di/app_dependencies.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/features/navigation/presentation/screens/role_selection_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets(
    'AuthGate restores authenticated student directly to StudentDashboardScreen',
    (tester) async {
      final dependencies = await AppDependencies.local();
      await dependencies.repositories.auth.register(
        name: 'Ayesha Student',
        email: 'ayesha@example.com',
        password: 'password123',
        role: 'student',
      );
      await dependencies.providers.auth.initialize();

      await tester.pumpWidget(TutorTimeApp.fromDependencies(dependencies));
      await tester.pumpAndSettle();

      expect(find.byType(StudentDashboardScreen), findsOneWidget);
      expect(find.byType(RoleSelectionScreen), findsNothing);
    },
  );

  testWidgets(
    'AuthGate restores authenticated tutor directly to TutorDashboardScreen',
    (tester) async {
      final dependencies = await AppDependencies.local();
      await dependencies.repositories.auth.register(
        name: 'Nusrat Tutor',
        email: 'nusrat@example.com',
        password: 'password123',
        role: 'tutor',
      );
      await dependencies.providers.auth.initialize();

      await tester.pumpWidget(TutorTimeApp.fromDependencies(dependencies));
      await tester.pumpAndSettle();

      expect(find.byType(TutorDashboardScreen), findsOneWidget);
      expect(find.byType(RoleSelectionScreen), findsNothing);
    },
  );

  testWidgets(
    'RoleGuard blocks mismatched role and unauthenticated dashboard access',
    (tester) async {
      final dependencies = await AppDependencies.local();

      await tester.pumpWidget(
        TutorTimeApp(
          authProvider: dependencies.providers.auth,
          tutorDiscoveryProvider: dependencies.providers.tutorDiscovery,
          availabilityProvider: dependencies.providers.availability,
          slotProvider: dependencies.providers.slot,
          bookingProvider: dependencies.providers.booking,
        ),
      );
      expect(find.byType(RoleSelectionScreen), findsOneWidget);

      await dependencies.providers.auth.register(
        name: 'Nusrat Tutor',
        email: 'nusrat@example.com',
        password: 'password123',
        role: 'tutor',
      );
      await tester.pumpAndSettle();

      // Even if StudentDashboardScreen is pushed directly while signed in as Tutor,
      // RoleGuard redirects to TutorDashboardScreen.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const StudentDashboardScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tutor Dashboard'), findsOneWidget);
      expect(find.text('Student Dashboard'), findsNothing);
    },
  );

  testWidgets(
    'Logout clears provider state and returns to RoleSelectionScreen',
    (tester) async {
      final dependencies = await AppDependencies.local();
      await dependencies.providers.auth.register(
        name: 'Nusrat Tutor',
        email: 'nusrat@example.com',
        password: 'password123',
        role: 'tutor',
      );
      final tutorId = dependencies.providers.auth.currentUser!.id;
      await dependencies.repositories.availability.saveWeeklyAvailability(
        WeeklyAvailability(
          tutorId: tutorId,
          dayOfWeek: DateTime.monday,
          intervals: const [
            AvailabilityInterval(startMinute: 540, endMinute: 720),
          ],
          timeZoneId: 'Asia/Dhaka',
        ),
      );
      await dependencies.providers.tutorDiscovery.loadTutors();
      await dependencies.providers.slot.generateSlots(
        tutorId: 'tutor-001',
        now: DateTime.utc(2027, 1, 1),
      );

      await tester.pumpWidget(TutorTimeApp.fromDependencies(dependencies));
      await tester.pumpAndSettle();

      expect(find.byType(TutorDashboardScreen), findsOneWidget);
      expect(dependencies.providers.tutorDiscovery.tutors, isNotEmpty);
      expect(
        dependencies.providers.availability.weeklyAvailability,
        isNotEmpty,
      );
      expect(dependencies.providers.slot.slots, isNotEmpty);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(dependencies.providers.auth.isAuthenticated, isFalse);
      expect(dependencies.providers.tutorDiscovery.tutors, isEmpty);
      expect(dependencies.providers.availability.weeklyAvailability, isEmpty);
      expect(dependencies.providers.slot.slots, isEmpty);
    },
  );
}
