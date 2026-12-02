import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/validators/tutor_profile_validator.dart';

void main() {
  group('TutorProfileValidator', () {
    const validProfile = TutorProfile(
      userId: 'tutor-001',
      subjects: ['Flutter', 'Dart'],
      biography: 'Mobile development tutor',
      sessionMinutes: 60,
      hourlyRate: 800,
      currency: 'BDT',
    );

    test('accepts a valid tutor profile', () {
      expect(
        () => TutorProfileValidator.validate(validProfile),
        returnsNormally,
      );
    });

    test('rejects an empty user ID', () {
      final profile = TutorProfile(
        userId: '',
        subjects: validProfile.subjects,
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: validProfile.hourlyRate,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects empty subjects', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: [],
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: validProfile.hourlyRate,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects blank subject entries', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: ['Flutter', ' '],
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: validProfile.hourlyRate,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects an empty biography', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: validProfile.subjects,
        biography: ' ',
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: validProfile.hourlyRate,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects non-positive session duration', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: validProfile.subjects,
        biography: validProfile.biography,
        sessionMinutes: 0,
        hourlyRate: validProfile.hourlyRate,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects non-positive hourly rate', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: validProfile.subjects,
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: 0,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects non-finite hourly rate', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: validProfile.subjects,
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: double.infinity,
        currency: validProfile.currency,
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });

    test('rejects an empty currency', () {
      final profile = TutorProfile(
        userId: validProfile.userId,
        subjects: validProfile.subjects,
        biography: validProfile.biography,
        sessionMinutes: validProfile.sessionMinutes,
        hourlyRate: validProfile.hourlyRate,
        currency: '',
      );

      expect(
        () => TutorProfileValidator.validate(profile),
        throwsArgumentError,
      );
    });
  });
}
