import '../../domain/tutor_profile.dart';

class TutorProfileMapper {
  const TutorProfileMapper._();

  static Map<String, dynamic> toMap(TutorProfile profile) {
    return {
      'userId': profile.userId,
      'subjects': List<String>.from(profile.subjects),
      'biography': profile.biography,
      'sessionMinutes': profile.sessionMinutes,
      'hourlyRate': profile.hourlyRate,
      'currency': profile.currency,
    };
  }

  static TutorProfile fromMap(Map<String, dynamic> map) {
    return TutorProfile(
      userId: map['userId'] as String,
      subjects: List<String>.unmodifiable(
        (map['subjects'] as List<dynamic>).cast<String>(),
      ),
      biography: map['biography'] as String,
      sessionMinutes: map['sessionMinutes'] as int,
      hourlyRate: (map['hourlyRate'] as num).toDouble(),
      currency: map['currency'] as String,
    );
  }
}
