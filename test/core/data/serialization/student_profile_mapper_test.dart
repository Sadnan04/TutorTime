import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/student_profile_mapper.dart';
import 'package:tutortime/core/domain/student_profile.dart';

void main() {
  group('StudentProfileMapper', () {
    final profile = StudentProfile(
      userId: 'student-1',
      educationLevel: 'University',
      learningGoals: ['Mathematics', 'Physics', 'Programming'],
    );

    test('preserves profile fields through a round trip', () {
      final restored = StudentProfileMapper.fromMap(
        StudentProfileMapper.toMap(profile),
      );

      expect(restored.userId, profile.userId);
      expect(restored.educationLevel, profile.educationLevel);
      expect(restored.learningGoals, profile.learningGoals);
    });

    test('serializes learning goals as a list', () {
      final map = StudentProfileMapper.toMap(profile);

      expect(map['learningGoals'], ['Mathematics', 'Physics', 'Programming']);
    });

    test('restores learning goals as an unmodifiable list', () {
      final restored = StudentProfileMapper.fromMap(
        StudentProfileMapper.toMap(profile),
      );

      expect(
        () => restored.learningGoals.add('Chemistry'),
        throwsUnsupportedError,
      );
    });

    test('supports an empty learning goals list', () {
      final emptyProfile = StudentProfile(
        userId: 'student-2',
        educationLevel: 'College',
        learningGoals: [],
      );

      final restored = StudentProfileMapper.fromMap(
        StudentProfileMapper.toMap(emptyProfile),
      );

      expect(restored.learningGoals, isEmpty);
    });
  });
}
