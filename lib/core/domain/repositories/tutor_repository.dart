import '../tutor_profile.dart';

abstract interface class TutorRepository {
  Future<List<TutorProfile>> getAllTutors();

  Future<TutorProfile?> getTutorById(String tutorId);

  Future<void> saveTutorProfile(TutorProfile profile);
}
