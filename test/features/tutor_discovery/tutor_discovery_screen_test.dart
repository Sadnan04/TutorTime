import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/providers/slot_scope.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/features/tutor_discovery/presentation/screens/tutor_discovery_screen.dart';

Future<Widget> createTestWidget() async {
  final repository = InMemoryTutorRepository();

  for (final profile in SeedData.tutorProfiles) {
    await repository.saveTutorProfile(profile);
  }

  final provider = TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: repository,
      users: SeedData.users,
    ),
  );

  final slotProvider = SlotProvider(
    availabilityRepository: InMemoryAvailabilityRepository(
      initialWeeklyAvailability: SeedData.weeklyAvailability,
      initialTimeOffs: SeedData.timeOffs,
    ),
    tutorRepository: repository,
    slotGenerationService: SlotGenerationService(),
  );

  return SlotScope(
    notifier: slotProvider,
    child: TutorDiscoveryScope(
      notifier: provider,
      child: const MaterialApp(
        home: Scaffold(body: TutorDiscoveryScreen()),
      ),
    ),
  );
}

void main() {
  testWidgets('displays seeded tutors from the local repository', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Discover tutors'), findsOneWidget);
    expect(find.text('Search tutors', findRichText: true), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsOneWidget);
  });

  testWidgets('searches tutors by name', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Nusrat');
    await tester.pumpAndSettle();

    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsNothing);
  });

  testWidgets('searches tutors by subject', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Flutter');
    await tester.pumpAndSettle();

    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsNothing);
  });

  testWidgets('filters tutors by selected subject', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();

    expect(find.text('Fahim Ahmed'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsNothing);
  });

  testWidgets('shows an empty state when no tutors match', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'NoSuchTutor');
    await tester.pumpAndSettle();

    expect(find.text('No tutors found'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('clears search and restores tutor results', (tester) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Flutter');
    await tester.pumpAndSettle();
    expect(find.text('Fahim Ahmed'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsOneWidget);
  });

  testWidgets('opens tutor details and navigates to booking selection', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nusrat Jahan'));
    await tester.pumpAndSettle();

    expect(find.text('Tutor details'), findsOneWidget);
    expect(find.text('About the tutor'), findsOneWidget);
    expect(find.text('Session information'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Hourly note (informational only)'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue to booking'));
    await tester.tap(find.text('Continue to booking'));
    await tester.pumpAndSettle();

    expect(find.text('Select a session'), findsOneWidget);
    expect(find.text('Choose a date'), findsOneWidget);
    expect(find.text('Available times'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
  });

  testWidgets('clears the selected subject filter and restores all tutors', (
    tester,
  ) async {
    await tester.pumpWidget(await createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();

    expect(find.text('Fahim Ahmed'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('All subjects'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsOneWidget);
  });
}
