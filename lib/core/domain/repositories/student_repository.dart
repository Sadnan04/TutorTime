import '../student_profile.dart';

abstract interface class StudentRepository {
  Future<StudentProfile?> getStudentProfileByUserId(String userId);

  Future<void> saveStudentProfile(StudentProfile profile);
}
