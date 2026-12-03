import 'package:flutter/foundation.dart';

import '../domain/booking.dart';
import '../domain/booking_status.dart';
import '../domain/repositories/availability_repository.dart';
import '../domain/repositories/booking_repository.dart';
import '../domain/time_off.dart';
import '../domain/weekly_availability.dart';

class AvailabilityProvider extends ChangeNotifier {
  AvailabilityProvider(this._repository, {this._bookingRepository});

  final AvailabilityRepository _repository;
  final BookingRepository? _bookingRepository;

  List<WeeklyAvailability> _weeklyAvailability = const [];
  List<TimeOff> _timeOffs = const [];
  List<Booking> _conflictingBookings = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<WeeklyAvailability> get weeklyAvailability => _weeklyAvailability;
  List<TimeOff> get timeOffs => _timeOffs;
  List<Booking> get conflictingBookings => _conflictingBookings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  /// Returns active upcoming bookings for a tutor that overlap any entry in
  /// [candidateTimeOffs], without modifying any booking records.
  static List<Booking> findOverlappingActiveBookings({
    required Iterable<TimeOff> candidateTimeOffs,
    required Iterable<Booking> tutorBookings,
  }) {
    final timeOffRanges = candidateTimeOffs.toList();
    if (timeOffRanges.isEmpty) {
      return const <Booking>[];
    }

    final conflicts = tutorBookings.where((booking) {
      if (booking.status != BookingStatus.upcoming) {
        return false;
      }
      final bookingStart = booking.startAt.toUtc();
      final bookingEnd = booking.endAt.toUtc();

      return timeOffRanges.any((timeOff) {
        final timeOffStart = timeOff.startAt.toUtc();
        final timeOffEnd = timeOff.endAt.toUtc();
        return bookingStart.isBefore(timeOffEnd) &&
            bookingEnd.isAfter(timeOffStart);
      });
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

    return List<Booking>.unmodifiable(conflicts);
  }

  /// Checks and records upcoming bookings affected by [candidateTimeOffs].
  Future<List<Booking>> checkTimeOffConflicts({
    required String tutorId,
    required Iterable<TimeOff> candidateTimeOffs,
  }) async {
    final bookingRepo = _bookingRepository;
    if (bookingRepo == null || tutorId.trim().isEmpty) {
      _conflictingBookings = const [];
      notifyListeners();
      return _conflictingBookings;
    }

    final tutorBookings = await bookingRepo.getBookingsForTutor(tutorId);
    _conflictingBookings = findOverlappingActiveBookings(
      candidateTimeOffs: candidateTimeOffs,
      tutorBookings: tutorBookings,
    );
    notifyListeners();
    return _conflictingBookings;
  }

  void clearConflicts() {
    if (_conflictingBookings.isEmpty) return;
    _conflictingBookings = const [];
    notifyListeners();
  }

  Future<void> loadAvailability(String tutorId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getWeeklyAvailability(tutorId),
        _repository.getTimeOffs(tutorId),
      ]);

      _weeklyAvailability = results[0] as List<WeeklyAvailability>;
      _timeOffs = results[1] as List<TimeOff>;
    } catch (error) {
      _errorMessage = _formatError(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> _runSave(String tutorId, Future<void> Function() action) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      await loadAvailability(tutorId);
      return _errorMessage == null;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> saveWeeklyAvailability(WeeklyAvailability availability) {
    return _runSave(
      availability.tutorId,
      () => _repository.saveWeeklyAvailability(availability),
    );
  }

  Future<bool> saveTimeOff(TimeOff timeOff) async {
    if (timeOff.id.trim().isEmpty || timeOff.tutorId.trim().isEmpty) {
      _errorMessage = 'Time-off ID and tutor ID are required.';
      notifyListeners();
      return false;
    }

    if (!timeOff.endAt.isAfter(timeOff.startAt)) {
      _errorMessage = 'Time-off end must be after its start.';
      notifyListeners();
      return false;
    }

    return _runSave(timeOff.tutorId, () async {
      final conflicts = await checkTimeOffConflicts(
        tutorId: timeOff.tutorId,
        candidateTimeOffs: [timeOff],
      );
      if (conflicts.isNotEmpty) {
        throw StateError(
          'Resolve ${conflicts.length} conflicting booking(s) before saving time off.',
        );
      }
      await _repository.saveTimeOff(timeOff);
    });
  }

  Future<bool> deleteTimeOff({
    required String timeOffId,
    required String tutorId,
  }) {
    return _runSave(tutorId, () => _repository.deleteTimeOff(timeOffId));
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void reset() {
    _weeklyAvailability = const [];
    _timeOffs = const [];
    _conflictingBookings = const [];
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    notifyListeners();
  }

  String _formatError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Invalid argument(s): ', '');
  }
}
