import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/user_role.dart';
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
    TutorDiscoveryService(tutorRepository: repository, users: SeedData.users),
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
      child: const MaterialApp(home: Scaffold(body: TutorDiscoveryScreen())),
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

  testWidgets('keeps tutor with no slots visible with No slots label', (
    tester,
  ) async {
    final repository = InMemoryTutorRepository();
    for (final profile in SeedData.tutorProfiles) {
      await repository.saveTutorProfile(profile);
    }

    // Only tutor-001 has weekly availability; tutor-002 has none.
    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: [
        SeedData.weeklyAvailability.firstWhere(
          (item) => item.tutorId == 'tutor-001',
        ),
      ],
    );

    final provider = TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: repository,
        users: SeedData.users,
        availabilityRepository: availabilityRepository,
      ),
    );

    await tester.pumpWidget(
      TutorDiscoveryScope(
        notifier: provider,
        child: const MaterialApp(home: Scaffold(body: TutorDiscoveryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsOneWidget);
    expect(find.text('No slots'), findsOneWidget);
  });

  testWidgets(
    'shows Load more button when more than 30 tutors exist and loads next page',
    (tester) async {
      final repository = InMemoryTutorRepository();
      final users = <AppUser>[];

      for (var i = 1; i <= 32; i++) {
        final id = 'tutor-${i.toString().padLeft(3, '0')}';
        users.add(
          AppUser(
            id: id,
            name: 'Tutor $i',
            email: '$id@example.com',
            role: UserRole.tutor,
          ),
        );
        await repository.saveTutorProfile(
          TutorProfile(
            userId: id,
            subjects: const ['Mathematics'],
            biography: 'Experienced tutor $i.',
            sessionMinutes: 60,
            hourlyRate: 500,
            currency: 'BDT',
          ),
        );
      }

      final provider = TutorDiscoveryProvider(
        TutorDiscoveryService(tutorRepository: repository, users: users),
      );

      await tester.pumpWidget(
        TutorDiscoveryScope(
          notifier: provider,
          child: const MaterialApp(
            home: Scaffold(body: TutorDiscoveryScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(provider.tutors, hasLength(30));
      expect(provider.hasMore, isTrue);

      await tester.drag(find.byType(ListView), const Offset(0, -10000));
      await tester.pumpAndSettle();

      expect(find.text('Load more'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();

      expect(provider.tutors, hasLength(32));
      expect(provider.hasMore, isFalse);
    },
  );

  testWidgets('keeps tutor with no slots visible with No slots label', (
    tester,
  ) async {
    final repository = InMemoryTutorRepository();
    for (final profile in SeedData.tutorProfiles) {
      await repository.saveTutorProfile(profile);
    }

    // Only tutor-001 has weekly availability; tutor-002 has none.
    final availabilityRepository = InMemoryAvailabilityRepository(
      initialWeeklyAvailability: [
        SeedData.weeklyAvailability.firstWhere(
          (item) => item.tutorId == 'tutor-001',
        ),
      ],
    );

    final provider = TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: repository,
        users: SeedData.users,
        availabilityRepository: availabilityRepository,
      ),
    );

    await tester.pumpWidget(
      TutorDiscoveryScope(
        notifier: provider,
        child: const MaterialApp(
          home: Scaffold(body: TutorDiscoveryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Fahim Ahmed'), findsOneWidget);
    expect(find.text('No slots'), findsOneWidget);
  });

  testWidgets('shows Load more button when more than 30 tutors exist and loads next page', (
    tester,
  ) async {
    final repository = InMemoryTutorRepository();
    final users = <AppUser>[];

    for (var i = 1; i <= 32; i++) {
      final id = 'tutor-${i.toString().padLeft(3, '0')}';
      users.add(
        AppUser(
          id: id,
          name: 'Tutor $i',
          email: '$id@example.com',
          role: UserRole.tutor,
        ),
      );
      await repository.saveTutorProfile(
        TutorProfile(
          userId: id,
          subjects: const ['Mathematics'],
          biography: 'Experienced tutor $i.',
          sessionMinutes: 60,
          hourlyRate: 500,
          currency: 'BDT',
        ),
      );
    }

    final provider = TutorDiscoveryProvider(
      TutorDiscoveryService(
        tutorRepository: repository,
        users: users,
      ),
    );

    await tester.pumpWidget(
      TutorDiscoveryScope(
        notifier: provider,
        child: const MaterialApp(
          home: Scaffold(body: TutorDiscoveryScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(provider.tutors, hasLength(30));
    expect(provider.hasMore, isTrue);

    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pumpAndSettle();

    expect(find.text('Load more'), findsOneWidget);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(provider.tutors, hasLength(32));
    expect(provider.hasMore, isFalse);
  });
}
