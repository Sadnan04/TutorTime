import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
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
      final result = await service.getTutors(
        searchQuery: 'Astronomy',
      );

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
  });
}
