import '../../domain/student_profile.dart';

class StudentProfileMapper {
  const StudentProfileMapper._();

  static Map<String, dynamic> toMap(StudentProfile profile) {
    return {
      'userId': profile.userId,
      'educationLevel': profile.educationLevel,
      'learningGoals': List<String>.from(profile.learningGoals),
    };
  }

  static StudentProfile fromMap(Map<String, dynamic> map) {
    return StudentProfile(
      userId: map['userId'] as String,
      educationLevel: map['educationLevel'] as String,
      learningGoals: List<String>.unmodifiable(
        (map['learningGoals'] as List<dynamic>).cast<String>(),
      ),
    );
  }
}
