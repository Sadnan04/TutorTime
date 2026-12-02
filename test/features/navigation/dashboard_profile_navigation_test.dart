import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';

Widget createTestApp(Widget screen) {
  final tutorRepository = InMemoryTutorRepository();
  for (final profile in SeedData.tutorProfiles) {
    tutorRepository.saveTutorProfile(profile);
  }
  final provider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
    ),
  );
  return TutorDiscoveryScope(
    notifier: provider,
    child: MaterialApp(home: screen),
  );
}

void main() {
  testWidgets('Student Profile destination displays Sadnan', (tester) async {
    await tester.pumpWidget(createTestApp(const StudentDashboardScreen()));
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(find.text('Student'), findsNWidgets(2));
    expect(find.text('Sessions booked'), findsOneWidget);
  });

  testWidgets('Tutor Profile destination displays Rayhanul Islam', (
    tester,
  ) async {
    await tester.pumpWidget(createTestApp(const TutorDashboardScreen()));
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Tutor'), findsNWidgets(2));
    expect(find.text('Sessions taught'), findsOneWidget);
  });
}
