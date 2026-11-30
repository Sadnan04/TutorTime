import 'package:flutter/foundation.dart';

@immutable
class TutorProfile {
  const TutorProfile({
    required this.userId,
    required this.subjects,
    required this.biography,
    required this.sessionMinutes,
    required this.hourlyRate,
    required this.currency,
  });

  final String userId;
  final List<String> subjects;
  final String biography;
  final int sessionMinutes;
  final double hourlyRate;
  final String currency;
}
