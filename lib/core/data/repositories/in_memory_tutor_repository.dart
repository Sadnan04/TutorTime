import '../../domain/repositories/tutor_repository.dart';
import '../../domain/tutor_profile.dart';

class InMemoryTutorRepository implements TutorRepository {
  final Map<String, TutorProfile> _tutors = {};

  @override
  Future<List<TutorProfile>> getAllTutors() async {
    return List.unmodifiable(_tutors.values);
  }

  @override
  Future<TutorProfile?> getTutorById(String tutorId) async {
    return _tutors[tutorId];
  }

  @override
  Future<void> saveTutorProfile(TutorProfile profile) async {
    final safeProfile = TutorProfile(
      userId: profile.userId,
      subjects: List.unmodifiable(profile.subjects),
      biography: profile.biography,
      sessionMinutes: profile.sessionMinutes,
      hourlyRate: profile.hourlyRate,
      currency: profile.currency,
    );

    _tutors[profile.userId] = safeProfile;
  }
}
