import '../../../core/domain/app_user.dart';
import '../../../core/domain/booking.dart';
import '../../../core/domain/repositories/availability_repository.dart';
import '../../../core/domain/repositories/booking_repository.dart';
import '../../../core/domain/repositories/tutor_repository.dart';
import '../../../core/domain/time_off.dart';
import '../../../core/domain/tutor_profile.dart';
import '../../../core/domain/user_role.dart';
import '../../../core/domain/weekly_availability.dart';
import '../../booking/data/slot_generation_service.dart';
import '../domain/tutor_discovery_item.dart';

typedef TutorUserLookup = Future<Map<String, AppUser>> Function(
  Iterable<String> userIds,
);

/// Paginated result returned by [TutorDiscoveryService.getTutorsPage].
class TutorDiscoveryPage {
  const TutorDiscoveryPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });

  final List<TutorDiscoveryItem> items;
  final bool hasMore;
  final String? nextCursor;
}

class TutorDiscoveryService {
  TutorDiscoveryService({
    required this._tutorRepository,
    List<AppUser> users = const [],
    this._userLookup,
    this._availabilityRepository,
    this._bookingRepository,
    SlotGenerationService? slotGenerationService,
    DateTime Function()? clock,
  }) : _users = List.unmodifiable(users),
       _slotGenerationService =
           slotGenerationService ?? SlotGenerationService(),
       _clock = clock ?? DateTime.now;

  final TutorRepository _tutorRepository;
  final List<AppUser> _users;
  final TutorUserLookup? _userLookup;
  final AvailabilityRepository? _availabilityRepository;
  final BookingRepository? _bookingRepository;
  final SlotGenerationService _slotGenerationService;
  final DateTime Function() _clock;

  Future<List<TutorDiscoveryItem>> getTutors({
    String searchQuery = '',
    String? subject,
    int limit = 30,
  }) async {
    final page = await getTutorsPage(
      searchQuery: searchQuery,
      subject: subject,
      limit: limit,
    );
    return page.items;
  }

  Future<TutorDiscoveryPage> getTutorsPage({
    String searchQuery = '',
    String? subject,
    int limit = 30,
    String? startAfterTutorId,
  }) async {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Limit must be positive.');
    }

    final normalizedQuery = searchQuery.trim().toLowerCase();
    final normalizedSubject = subject?.trim().toLowerCase();
    final hasFilter =
        normalizedQuery.isNotEmpty ||
        (normalizedSubject != null && normalizedSubject.isNotEmpty);

    final repo = _tutorRepository;
    if (repo is PaginatedTutorRepository) {
      return _loadPaginatedTutors(
        repo: repo,
        normalizedQuery: normalizedQuery,
        normalizedSubject: normalizedSubject,
        hasFilter: hasFilter,
        limit: limit,
        startAfterTutorId: startAfterTutorId,
      );
    }

    final profiles = await _tutorRepository.getAllTutors();
    final items = await _buildFilteredItems(
      profiles: profiles,
      normalizedQuery: normalizedQuery,
      normalizedSubject: normalizedSubject,
    );

    final bounded = items.take(limit).toList();
    return TutorDiscoveryPage(
      items: List<TutorDiscoveryItem>.unmodifiable(bounded),
      hasMore: false,
    );
  }

  Future<TutorDiscoveryPage> _loadPaginatedTutors({
    required PaginatedTutorRepository repo,
    required String normalizedQuery,
    required String? normalizedSubject,
    required bool hasFilter,
    required int limit,
    required String? startAfterTutorId,
  }) async {
    final collected = <TutorDiscoveryItem>[];
    var cursor = startAfterTutorId;
    var hasMore = false;

    while (true) {
      final page = await repo.getTutorsPage(
        limit: limit,
        startAfterTutorId: cursor,
      );

      final items = await _buildFilteredItems(
        profiles: page.tutors,
        normalizedQuery: normalizedQuery,
        normalizedSubject: normalizedSubject,
      );

      collected.addAll(items);
      hasMore = page.hasMore;
      cursor = page.nextCursor;

      if (!hasFilter ||
          collected.length >= limit ||
          !hasMore ||
          cursor == null) {
        break;
      }
    }

    return TutorDiscoveryPage(
      items: List<TutorDiscoveryItem>.unmodifiable(collected),
      hasMore: hasMore,
      nextCursor: cursor,
    );
  }

  Future<List<TutorDiscoveryItem>> _buildFilteredItems({
    required List<TutorProfile> profiles,
    required String normalizedQuery,
    required String? normalizedSubject,
  }) async {
    if (profiles.isEmpty) {
      return const <TutorDiscoveryItem>[];
    }

    final usersById = <String, AppUser>{
      for (final user in _users)
        if (user.role == UserRole.tutor) user.id: user,
    };

    final missingUserIds = profiles
        .map((profile) => profile.userId)
        .where((id) => !usersById.containsKey(id))
        .toSet();

    if (missingUserIds.isNotEmpty && _userLookup != null) {
      final fetched = await _userLookup(missingUserIds);
      usersById.addAll(fetched);
    }

    final matched = <({TutorProfile profile, AppUser? user})>[];
    for (final profile in profiles) {
      final user = usersById[profile.userId];
      final displayName = (user?.name.trim().isNotEmpty ?? false)
          ? user!.name.trim()
          : 'Unknown user';

      final matchesQuery =
          normalizedQuery.isEmpty ||
          displayName.toLowerCase().contains(normalizedQuery) ||
          profile.subjects.any(
            (value) => value.toLowerCase().contains(normalizedQuery),
          );

      final matchesSubject =
          normalizedSubject == null ||
          normalizedSubject.isEmpty ||
          profile.subjects.any(
            (value) => value.toLowerCase() == normalizedSubject,
          );

      if (matchesQuery && matchesSubject) {
        matched.add((profile: profile, user: user));
      }
    }

    final availabilityFlags = await _resolveAvailabilityFlags(
      matched.map((entry) => entry.profile),
    );

    final results = <TutorDiscoveryItem>[];
    for (final entry in matched) {
      final profile = entry.profile;
      final user = entry.user;
      final displayName = (user?.name.trim().isNotEmpty ?? false)
          ? user!.name.trim()
          : 'Unknown user';

      results.add(
        TutorDiscoveryItem(
          userId: profile.userId,
          name: displayName,
          email: user?.email ?? '',
          profile: profile,
          hasAvailableSlots: availabilityFlags[profile.userId] ?? true,
        ),
      );
    }

    return results;
  }

  Future<Map<String, bool>> _resolveAvailabilityFlags(
    Iterable<TutorProfile> profiles,
  ) async {
    final availabilityRepo = _availabilityRepository;
    if (availabilityRepo == null) {
      return const <String, bool>{};
    }

    final now = _clock();
    final entries = await Future.wait(
      profiles.map((profile) async {
        if (profile.sessionMinutes != 30 && profile.sessionMinutes != 60) {
          return MapEntry(profile.userId, false);
        }

        final weekly = await availabilityRepo.getWeeklyAvailability(
          profile.userId,
        );
        final timeOffs = await availabilityRepo.getTimeOffs(profile.userId);
        final bookingRepo = _bookingRepository;
        final bookings = bookingRepo == null
            ? const <Booking>[]
            : bookingRepo is BookedSlotReadRepository
            ? await (bookingRepo as BookedSlotReadRepository)
                  .getBookedSlotsForTutor(profile.userId)
            : await bookingRepo.getBookingsForTutor(profile.userId);

        final slots = _slotGenerationService.generateSlots(
          tutorId: profile.userId,
          weeklyAvailability: List<WeeklyAvailability>.of(weekly),
          timeOffs: List<TimeOff>.of(timeOffs),
          sessionMinutes: profile.sessionMinutes,
          now: now,
          days: 14,
          activeBookings: bookings,
        );

        return MapEntry(profile.userId, slots.isNotEmpty);
      }),
    );

    return Map<String, bool>.fromEntries(entries);
  }

  Future<List<String>> getAvailableSubjects() async {
    final profiles = await _tutorRepository.getAllTutors();
    final subjects = <String>{};

    for (final profile in profiles) {
      subjects.addAll(
        profile.subjects
            .map((subject) => subject.trim())
            .where((subject) => subject.isNotEmpty),
      );
    }

    final result = subjects.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return List.unmodifiable(result);
  }
}
