import '../../domain/repositories/tutor_repository.dart';
import '../../domain/tutor_profile.dart';
import '../../domain/validators/tutor_profile_validator.dart';

class InMemoryTutorRepository implements PaginatedTutorRepository {
  final Map<String, TutorProfile> _tutors = {};

  @override
  Future<List<TutorProfile>> getAllTutors() async {
    return List.unmodifiable(_tutors.values);
  }

  @override
  Future<TutorPage> getTutorsPage({
    int limit = 30,
    String? startAfterTutorId,
  }) async {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Limit must be positive.');
    }

    final sortedIds = _tutors.keys.toList()..sort();
    var startIndex = 0;

    if (startAfterTutorId != null && startAfterTutorId.trim().isNotEmpty) {
      final cursorIndex = sortedIds.indexOf(startAfterTutorId.trim());
      if (cursorIndex >= 0) {
        startIndex = cursorIndex + 1;
      } else {
        startIndex = sortedIds.indexWhere(
          (id) => id.compareTo(startAfterTutorId.trim()) > 0,
        );
        if (startIndex < 0) {
          startIndex = sortedIds.length;
        }
      }
    }

    final endIndex = (startIndex + limit).clamp(0, sortedIds.length);
    final pageIds = sortedIds.sublist(startIndex, endIndex);
    final tutors = List<TutorProfile>.unmodifiable(
      pageIds.map((id) => _tutors[id]!),
    );
    final hasMore = endIndex < sortedIds.length;
    final nextCursor = hasMore && pageIds.isNotEmpty ? pageIds.last : null;

    return TutorPage(tutors: tutors, hasMore: hasMore, nextCursor: nextCursor);
  }

  @override
  Future<TutorProfile?> getTutorById(String tutorId) async {
    return _tutors[tutorId];
  }

  @override
  Future<void> saveTutorProfile(TutorProfile profile) async {
    TutorProfileValidator.validate(profile);

    final safeProfile = TutorProfile(
      userId: profile.userId,
      subjects: List.unmodifiable(
        profile.subjects.map((subject) => subject.trim()),
      ),
      biography: profile.biography.trim(),
      sessionMinutes: profile.sessionMinutes,
      hourlyRate: profile.hourlyRate,
      currency: profile.currency.trim().toUpperCase(),
    );

    _tutors[profile.userId] = safeProfile;
  }
}
