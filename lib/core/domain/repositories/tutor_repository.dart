import '../tutor_profile.dart';

/// Page of tutor profiles returned by paginated tutor queries.
class TutorPage {
  const TutorPage({
    required this.tutors,
    required this.hasMore,
    this.nextCursor,
  });

  final List<TutorProfile> tutors;
  final bool hasMore;
  final String? nextCursor;
}

abstract interface class TutorRepository {
  Future<List<TutorProfile>> getAllTutors();

  Future<TutorProfile?> getTutorById(String tutorId);

  Future<void> saveTutorProfile(TutorProfile profile);
}

/// Optional pagination capability for [TutorRepository] implementations.
abstract interface class PaginatedTutorRepository implements TutorRepository {
  Future<TutorPage> getTutorsPage({int limit = 30, String? startAfterTutorId});
}
