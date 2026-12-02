import '../tutor_profile.dart';

class TutorProfileValidator {
  const TutorProfileValidator._();

  static void validate(TutorProfile profile) {
    if (profile.userId.trim().isEmpty) {
      throw ArgumentError('Tutor user ID is required.');
    }

    if (profile.subjects.isEmpty ||
        profile.subjects.any((subject) => subject.trim().isEmpty)) {
      throw ArgumentError('At least one valid subject is required.');
    }

    if (profile.biography.trim().isEmpty) {
      throw ArgumentError('Biography is required.');
    }

    if (profile.sessionMinutes <= 0) {
      throw ArgumentError('Session duration must be greater than zero.');
    }

    if (!profile.hourlyRate.isFinite || profile.hourlyRate <= 0) {
      throw ArgumentError('Hourly rate must be a positive valid amount.');
    }

    if (profile.currency.trim().isEmpty) {
      throw ArgumentError('Currency is required.');
    }
  }
}
