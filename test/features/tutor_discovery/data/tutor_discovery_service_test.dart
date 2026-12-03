import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';

void main() {
  group('TutorDiscoveryService', () {
    late InMemoryTutorRepository repository;
    late TutorDiscoveryService service;

    setUp(() async {
      repository = InMemoryTutorRepository();

      for (final profile in SeedData.tutorProfiles) {
        await repository.saveTutorProfile(profile);
      }

      service = TutorDiscoveryService(
        tutorRepository: repository,
        users: SeedData.users,
      );
    });

    test('retrieves all seeded tutors', () async {
      final result = await service.getTutors();

      expect(result, hasLength(2));
      expect(result.map((tutor) => tutor.name), contains('Nusrat Jahan'));
      expect(result.map((tutor) => tutor.name), contains('Fahim Ahmed'));
    });

    test('searches tutors by name', () async {
      final result = await service.getTutors(searchQuery: 'Nusrat');

      expect(result, hasLength(1));
      expect(result.first.name, 'Nusrat Jahan');
    });

    test('searches tutors by subject', () async {
      final result = await service.getTutors(searchQuery: 'Flutter');

      expect(result, hasLength(1));
      expect(result.first.name, 'Nusrat Jahan');
    });

    test('filters by exact subject', () async {
      final result = await service.getTutors(subject: 'Physics');

      expect(result, hasLength(1));
      expect(result.first.name, 'Fahim Ahmed');
    });

    test('matches names and subjects case-insensitively', () async {
      final byName = await service.getTutors(searchQuery: 'FAHIM');
      final bySubject = await service.getTutors(searchQuery: 'mathematics');

      expect(byName, hasLength(1));
      expect(bySubject, hasLength(1));
    });

    test('returns an empty list when no tutor matches', () async {
      final result = await service.getTutors(searchQuery: 'Astronomy');

      expect(result, isEmpty);
    });

    test('returns unique sorted available subjects', () async {
      final result = await service.getAvailableSubjects();

      expect(result, [
        'Dart',
        'Flutter',
        'Mathematics',
        'Physics',
        'Programming',
      ]);
    });

    test('returns an unmodifiable tutor list', () async {
      final result = await service.getTutors();

      expect(() => result.clear(), throwsUnsupportedError);
    });

    test(
      'resolves users via userLookup and falls back to Unknown user',
      () async {
        await repository.saveTutorProfile(
          const TutorProfile(
            userId: 'tutor-003',
            subjects: ['Chemistry'],
            biography: 'Lab tutor.',
            sessionMinutes: 60,
            hourlyRate: 700,
            currency: 'BDT',
          ),
        );
        await repository.saveTutorProfile(
          const TutorProfile(
            userId: 'tutor-004',
            subjects: ['Biology'],
            biography: 'Bio tutor.',
            sessionMinutes: 60,
            hourlyRate: 650,
            currency: 'BDT',
          ),
        );

        final dynamicService = TutorDiscoveryService(
          tutorRepository: repository,
          userLookup: (ids) async => {
            'tutor-003': const AppUser(
              id: 'tutor-003',
              name: 'Kamal Uddin',
              email: 'kamal@example.com',
              role: UserRole.tutor,
            ),
          },
        );

        final items = await dynamicService.getTutors();
        final byId = {for (final item in items) item.userId: item};

        expect(byId['tutor-003']!.name, 'Kamal Uddin');
        expect(byId['tutor-004']!.name, 'Unknown user');
      },
    );

    test(
      'marks tutors without upcoming slots as hasAvailableSlots false',
      () async {
        final availabilityRepository = InMemoryAvailabilityRepository(
          initialWeeklyAvailability: [
            WeeklyAvailability(
              tutorId: 'tutor-001',
              dayOfWeek: DateTime.monday,
              intervals: const [
                AvailabilityInterval(startMinute: 540, endMinute: 720),
              ],
              timeZoneId: 'Asia/Dhaka',
            ),
          ],
        );

        final availabilityAwareService = TutorDiscoveryService(
          tutorRepository: repository,
          users: SeedData.users,
          availabilityRepository: availabilityRepository,
          clock: () => DateTime.utc(2027, 1, 3, 8),
        );

        final items = await availabilityAwareService.getTutors();
        final byId = {for (final item in items) item.userId: item};

        expect(byId['tutor-001']!.hasAvailableSlots, isTrue);
        expect(byId['tutor-002']!.hasAvailableSlots, isFalse);
      },
    );

    test(
      'combines name search and subject filter across paginated tutors',
      () async {
        await repository.saveTutorProfile(
          const TutorProfile(
            userId: 'tutor-003',
            subjects: ['Physics'],
            biography: 'Quantum tutor.',
            sessionMinutes: 60,
            hourlyRate: 900,
            currency: 'BDT',
          ),
        );

        final pagedService = TutorDiscoveryService(
          tutorRepository: repository,
          users: [
            ...SeedData.users,
            const AppUser(
              id: 'tutor-003',
              name: 'Fahim Uddin',
              email: 'fahim.u@example.com',
              role: UserRole.tutor,
            ),
          ],
        );

        final page1 = await pagedService.getTutorsPage(limit: 2);
        expect(page1.items, hasLength(2));
        expect(page1.hasMore, isTrue);

        final page2 = await pagedService.getTutorsPage(
          limit: 2,
          startAfterTutorId: page1.nextCursor,
        );
        expect(page2.items, hasLength(1));
        expect(page2.hasMore, isFalse);

        final filtered = await pagedService.getTutors(
          searchQuery: 'Uddin',
          subject: 'Physics',
        );
        expect(filtered, hasLength(1));
        expect(filtered.first.userId, 'tutor-003');
      },
    );

    test('resolves users via userLookup and falls back to Unknown user', () async {
      await repository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-003',
          subjects: ['Chemistry'],
          biography: 'Lab tutor.',
          sessionMinutes: 60,
          hourlyRate: 700,
          currency: 'BDT',
        ),
      );
      await repository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-004',
          subjects: ['Biology'],
          biography: 'Bio tutor.',
          sessionMinutes: 60,
          hourlyRate: 650,
          currency: 'BDT',
        ),
      );

      final dynamicService = TutorDiscoveryService(
        tutorRepository: repository,
        userLookup: (ids) async => {
          'tutor-003': const AppUser(
            id: 'tutor-003',
            name: 'Kamal Uddin',
            email: 'kamal@example.com',
            role: UserRole.tutor,
          ),
        },
      );

      final items = await dynamicService.getTutors();
      final byId = {for (final item in items) item.userId: item};

      expect(byId['tutor-003']!.name, 'Kamal Uddin');
      expect(byId['tutor-004']!.name, 'Unknown user');
    });

    test('marks tutors without upcoming slots as hasAvailableSlots false', () async {
      final availabilityRepository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          WeeklyAvailability(
            tutorId: 'tutor-001',
            dayOfWeek: DateTime.monday,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 720),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        ],
      );

      final availabilityAwareService = TutorDiscoveryService(
        tutorRepository: repository,
        users: SeedData.users,
        availabilityRepository: availabilityRepository,
        clock: () => DateTime.utc(2027, 1, 3, 8),
      );

      final items = await availabilityAwareService.getTutors();
      final byId = {for (final item in items) item.userId: item};

      expect(byId['tutor-001']!.hasAvailableSlots, isTrue);
      expect(byId['tutor-002']!.hasAvailableSlots, isFalse);
    });

    test('combines name search and subject filter across paginated tutors', () async {
      await repository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-003',
          subjects: ['Physics'],
          biography: 'Quantum tutor.',
          sessionMinutes: 60,
          hourlyRate: 900,
          currency: 'BDT',
        ),
      );

      final pagedService = TutorDiscoveryService(
        tutorRepository: repository,
        users: [
          ...SeedData.users,
          const AppUser(
            id: 'tutor-003',
            name: 'Fahim Uddin',
            email: 'fahim.u@example.com',
            role: UserRole.tutor,
          ),
        ],
      );

      final page1 = await pagedService.getTutorsPage(limit: 2);
      expect(page1.items, hasLength(2));
      expect(page1.hasMore, isTrue);

      final page2 = await pagedService.getTutorsPage(
        limit: 2,
        startAfterTutorId: page1.nextCursor,
      );
      expect(page2.items, hasLength(1));
      expect(page2.hasMore, isFalse);

      final filtered = await pagedService.getTutors(
        searchQuery: 'Uddin',
        subject: 'Physics',
      );
      expect(filtered, hasLength(1));
      expect(filtered.first.userId, 'tutor-003');
    });
  });
}
