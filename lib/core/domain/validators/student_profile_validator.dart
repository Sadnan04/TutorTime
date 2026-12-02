import '../student_profile.dart';

class StudentProfileValidator {
  const StudentProfileValidator._();

  static void validate(StudentProfile profile) {
    if (profile.userId.trim().isEmpty) {
      throw ArgumentError('Student user ID is required.');
    }

    if (profile.educationLevel.trim().isEmpty) {
      throw ArgumentError('Education level is required.');
    }

    if (profile.learningGoals.isEmpty ||
        profile.learningGoals.any((goal) => goal.trim().isEmpty)) {
      throw ArgumentError('At least one valid learning goal is required.');
    }
  }
}
