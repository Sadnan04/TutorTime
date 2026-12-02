import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/domain/student_profile.dart';

void main() {
  group('InMemoryStudentRepository', () {
    late InMemoryStudentRepository repository;

    final student = StudentProfile(
      userId: 'student-001',
      educationLevel: 'Undergraduate',
      learningGoals: ['Flutter', 'Dart'],
    );

    setUp(() async {
      repository = InMemoryStudentRepository();
      await repository.saveStudentProfile(student);
    });

    test('finds a student profile by user ID', () async {
      final result = await repository.getStudentProfileByUserId('student-001');

      expect(result, isNotNull);
      expect(result!.educationLevel, 'Undergraduate');
    });

    test('returns null for an unknown user ID', () async {
      final result = await repository.getStudentProfileByUserId('unknown');

      expect(result, isNull);
    });

    test('updates an existing student profile', () async {
      final updatedStudent = StudentProfile(
        userId: 'student-001',
        educationLevel: 'Graduate',
        learningGoals: ['Advanced Flutter'],
      );

      await repository.saveStudentProfile(updatedStudent);

      final result = await repository.getStudentProfileByUserId('student-001');

      expect(result!.educationLevel, 'Graduate');
      expect(result.learningGoals, ['Advanced Flutter']);
    });

    test('returns an unmodifiable learning goals list', () async {
      final result = await repository.getStudentProfileByUserId('student-001');

      expect(
        () => result!.learningGoals.add('Mathematics'),
        throwsUnsupportedError,
      );
    });
  });
}
