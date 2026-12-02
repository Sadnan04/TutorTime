import '../../domain/repositories/student_repository.dart';
import '../../domain/student_profile.dart';
import '../../domain/validators/student_profile_validator.dart';

class InMemoryStudentRepository implements StudentRepository {
  final Map<String, StudentProfile> _students = {};

  @override
  Future<StudentProfile?> getStudentProfileByUserId(String userId) async {
    return _students[userId];
  }

  @override
  Future<void> saveStudentProfile(StudentProfile profile) async {
    StudentProfileValidator.validate(profile);

    final safeProfile = StudentProfile(
      userId: profile.userId,
      educationLevel: profile.educationLevel.trim(),
      learningGoals: List.unmodifiable(
        profile.learningGoals.map((goal) => goal.trim()),
      ),
    );

    _students[profile.userId] = safeProfile;
  }
}
