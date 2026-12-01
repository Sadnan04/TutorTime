import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/tutor_profile_mapper.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';

void main() {
  group('TutorProfileMapper', () {
    final profile = TutorProfile(
      userId: 'tutor-1',
      subjects: ['Mathematics', 'Physics'],
      biography: 'Experienced university tutor.',
      sessionMinutes: 60,
      hourlyRate: 500.0,
      currency: 'BDT',
    );

    test('preserves all profile fields through a round trip', () {
      final restored = TutorProfileMapper.fromMap(
        TutorProfileMapper.toMap(profile),
      );

      expect(restored.userId, profile.userId);
      expect(restored.subjects, profile.subjects);
      expect(restored.biography, profile.biography);
      expect(restored.sessionMinutes, profile.sessionMinutes);
      expect(restored.hourlyRate, profile.hourlyRate);
      expect(restored.currency, profile.currency);
    });

    test('restores subjects as an unmodifiable list', () {
      final restored = TutorProfileMapper.fromMap(
        TutorProfileMapper.toMap(profile),
      );

      expect(() => restored.subjects.add('Chemistry'), throwsUnsupportedError);
    });

    test('converts numeric hourly rate to double', () {
      final map = TutorProfileMapper.toMap(profile);
      map['hourlyRate'] = 450;

      final restored = TutorProfileMapper.fromMap(map);

      expect(restored.hourlyRate, 450.0);
      expect(restored.hourlyRate, isA<double>());
    });

    test('supports an empty subjects list', () {
      final emptyProfile = TutorProfile(
        userId: 'tutor-2',
        subjects: [],
        biography: 'New tutor.',
        sessionMinutes: 30,
        hourlyRate: 300.0,
        currency: 'BDT',
      );

      final restored = TutorProfileMapper.fromMap(
        TutorProfileMapper.toMap(emptyProfile),
      );

      expect(restored.subjects, isEmpty);
    });
  });
}
