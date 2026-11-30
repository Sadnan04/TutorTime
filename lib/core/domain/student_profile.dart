import 'package:flutter/foundation.dart';

@immutable
class StudentProfile {
  const StudentProfile({
    required this.userId,
    required this.educationLevel,
    required this.learningGoals,
  });

  final String userId;
  final String educationLevel;
  final List<String> learningGoals;
}
