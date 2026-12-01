import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';

void main() {
  group('InMemoryTutorRepository', () {
    late InMemoryTutorRepository repository;

    final tutor = TutorProfile(
      userId: 'tutor-001',
      subjects: ['Flutter', 'Dart'],
      biography: 'Mobile development tutor',
      sessionMinutes: 60,
      hourlyRate: 800,
      currency: 'BDT',
    );

    setUp(() async {
      repository = InMemoryTutorRepository();
      await repository.saveTutorProfile(tutor);
    });

    test('returns saved tutors', () async {
      final tutors = await repository.getAllTutors();

      expect(tutors, hasLength(1));
      expect(tutors.first.userId, 'tutor-001');
    });

    test('finds a tutor by ID', () async {
      final result = await repository.getTutorById('tutor-001');

      expect(result, isNotNull);
      expect(result!.biography, 'Mobile development tutor');
    });

    test('returns null for an unknown tutor ID', () async {
      final result = await repository.getTutorById('unknown');

      expect(result, isNull);
    });

    test('updates an existing tutor profile', () async {
      final updatedTutor = TutorProfile(
        userId: 'tutor-001',
        subjects: ['Flutter'],
        biography: 'Updated biography',
        sessionMinutes: 90,
        hourlyRate: 1000,
        currency: 'BDT',
      );

      await repository.saveTutorProfile(updatedTutor);

      final result = await repository.getTutorById('tutor-001');

      expect(result!.biography, 'Updated biography');
      expect(result.sessionMinutes, 90);
      expect(result.hourlyRate, 1000);
    });

    test('returns an unmodifiable tutor list', () async {
      final tutors = await repository.getAllTutors();

      expect(() => tutors.clear(), throwsUnsupportedError);
    });

    test('returns an unmodifiable subjects list', () async {
      final result = await repository.getTutorById('tutor-001');

      expect(() => result!.subjects.add('Mathematics'), throwsUnsupportedError);
    });
  });
}
