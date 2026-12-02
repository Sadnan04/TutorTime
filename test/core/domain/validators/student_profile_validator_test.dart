import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/student_profile.dart';
import 'package:tutortime/core/domain/validators/student_profile_validator.dart';

void main() {
  group('StudentProfileValidator', () {
    test('accepts a valid student profile', () {
      const profile = StudentProfile(
        userId: 'student-001',
        educationLevel: 'Undergraduate',
        learningGoals: ['Flutter', 'Dart'],
      );

      expect(() => StudentProfileValidator.validate(profile), returnsNormally);
    });

    test('rejects an empty user ID', () {
      const profile = StudentProfile(
        userId: ' ',
        educationLevel: 'Undergraduate',
        learningGoals: ['Flutter'],
      );

      expect(
        () => StudentProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects an empty education level', () {
      const profile = StudentProfile(
        userId: 'student-001',
        educationLevel: '',
        learningGoals: ['Flutter'],
      );

      expect(
        () => StudentProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects empty learning goals', () {
      const profile = StudentProfile(
        userId: 'student-001',
        educationLevel: 'Undergraduate',
        learningGoals: [],
      );

      expect(
        () => StudentProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects blank learning goal entries', () {
      const profile = StudentProfile(
        userId: 'student-001',
        educationLevel: 'Undergraduate',
        learningGoals: ['Flutter', ' '],
      );

      expect(
        () => StudentProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });
  });
}
