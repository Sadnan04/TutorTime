import '../../../core/domain/tutor_profile.dart';

class TutorDiscoveryItem {
  const TutorDiscoveryItem({
    required this.userId,
    required this.name,
    required this.email,
    required this.profile,
  });

  final String userId;
  final String name;
  final String email;
  final TutorProfile profile;

  List<String> get subjects => profile.subjects;
  String get biography => profile.biography;
  int get sessionMinutes => profile.sessionMinutes;
  double get hourlyRate => profile.hourlyRate;
  String get currency => profile.currency;
}
