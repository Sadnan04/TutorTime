import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';

class _FailingTutorRepository extends InMemoryTutorRepository {
  @override
  Future<List<TutorProfile>> getAllTutors() async {
    throw Exception('Unable to load tutors.');
  }
}

void main() {
  group('TutorDiscoveryProvider', () {
    late InMemoryTutorRepository repository;
    late TutorDiscoveryService service;
    late TutorDiscoveryProvider provider;

    setUp(() async {
      repository = InMemoryTutorRepository();

      for (final profile in SeedData.tutorProfiles) {
        await repository.saveTutorProfile(profile);
      }

      service = TutorDiscoveryService(
        tutorRepository: repository,
        users: SeedData.users,
      );

      provider = TutorDiscoveryProvider(service);
    });

    tearDown(() {
      provider.dispose();
    });

    test('starts with empty results and no error', () {
      expect(provider.tutors, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.isEmpty, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test('loads tutors and available subjects', () async {
      await provider.loadTutors();

      expect(provider.tutors, hasLength(2));
      expect(provider.availableSubjects, contains('Flutter'));
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('searches tutors by name', () async {
      await provider.loadTutors(searchQuery: 'Nusrat');

      expect(provider.tutors, hasLength(1));
      expect(provider.tutors.first.name, 'Nusrat Jahan');
    });

    test('filters tutors by subject', () async {
      await provider.loadTutors(subject: 'Physics');

      expect(provider.tutors, hasLength(1));
      expect(provider.tutors.first.name, 'Fahim Ahmed');
    });

    test('exposes an empty state when no tutors match', () async {
      await provider.loadTutors(searchQuery: 'Astronomy');

      expect(provider.tutors, isEmpty);
      expect(provider.isEmpty, isTrue);
    });

    test('returns a tutor profile by tutor ID', () async {
      await provider.loadTutors();

      final profile = provider.getTutorProfile('tutor-001');

      expect(profile, isNotNull);
      expect(profile!.userId, 'tutor-001');
    });

    test('returns null for an unknown tutor ID', () async {
      await provider.loadTutors();

      expect(provider.getTutorProfile('unknown'), isNull);
    });

    test('exposes errors when loading fails', () async {
      final failingService = TutorDiscoveryService(
        tutorRepository: _FailingTutorRepository(),
        users: SeedData.users,
      );
      final failingProvider = TutorDiscoveryProvider(failingService);

      await failingProvider.loadTutors();

      expect(failingProvider.errorMessage, isNotNull);
      expect(failingProvider.tutors, isEmpty);
      expect(failingProvider.isLoading, isFalse);
      expect(failingProvider.isEmpty, isFalse);

      failingProvider.dispose();
    });

    test('clears an existing error', () async {
      final failingService = TutorDiscoveryService(
        tutorRepository: _FailingTutorRepository(),
        users: SeedData.users,
      );
      final failingProvider = TutorDiscoveryProvider(failingService);

      await failingProvider.loadTutors();
      failingProvider.clearError();

      expect(failingProvider.errorMessage, isNull);

      failingProvider.dispose();
    });
  });
}
