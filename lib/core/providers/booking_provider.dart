import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/booking/domain/booking_service.dart';
import '../domain/booking.dart';
import '../domain/booking_event.dart';
import '../domain/booking_status.dart';
import '../domain/repositories/booking_repository.dart';

typedef StudentNameLookup = Future<Map<String, String>> Function(
  Iterable<String> studentIds,
);

class BookingProvider extends ChangeNotifier {
  BookingProvider({
    required BookingService bookingService,
    required BookingRepository bookingRepository,
    DateTime Function()? clock,
    this.studentNameLookup,
    Map<String, String> initialStudentNames = const {},
  }) : _service = bookingService,
       _repository = bookingRepository,
       _clock = clock ?? DateTime.now,
       _initialStudentNames = Map.unmodifiable(initialStudentNames);

  static const int defaultPageSize = 30;

  final BookingService _service;
  final BookingRepository _repository;
  final DateTime Function() _clock;
  final StudentNameLookup? studentNameLookup;
  final Map<String, String> _initialStudentNames;

  bool isLoading = false;
  String? errorMessage;

  StreamSubscription<List<Booking>>? _studentBookingsSubscription;
  String? _watchedStudentId;
  int _studentBookingLimit = defaultPageSize;
  List<Booking> _studentBookings = const [];
  bool _isStudentBookingsLoading = false;
  bool _isLoadingMoreStudentBookings = false;
  String? _studentBookingsError;
  bool _isStudentBookingsOffline = false;

  StreamSubscription<List<Booking>>? _tutorBookingsSubscription;
  String? _watchedTutorId;
  DateTime? _tutorRangeStartUtc;
  DateTime? _tutorRangeEndUtc;
  int _tutorBookingLimit = defaultPageSize;
  List<Booking> _tutorBookings = const [];
  bool _isTutorBookingsLoading = false;
  bool _isLoadingMoreTutorBookings = false;
  String? _tutorBookingsError;
  bool _isTutorBookingsOffline = false;
  final Map<String, String> _resolvedStudentNames = {};
  bool _isDisposed = false;

  List<Booking> get studentBookings => _studentBookings;
  bool get isStudentBookingsLoading => _isStudentBookingsLoading;
  bool get isLoadingMoreStudentBookings => _isLoadingMoreStudentBookings;
  String? get studentBookingsError => _studentBookingsError;
  bool get isStudentBookingsOffline => _isStudentBookingsOffline;
  int get studentBookingLimit => _studentBookingLimit;
  bool get hasMoreStudentBookings =>
      _studentBookings.length >= _studentBookingLimit;

  List<Booking> get tutorBookings => _tutorBookings;
  bool get isTutorBookingsLoading => _isTutorBookingsLoading;
  bool get isLoadingMoreTutorBookings => _isLoadingMoreTutorBookings;
  String? get tutorBookingsError => _tutorBookingsError;
  bool get isTutorBookingsOffline => _isTutorBookingsOffline;
  int get tutorBookingLimit => _tutorBookingLimit;
  bool get hasMoreTutorBookings => _tutorBookings.length >= _tutorBookingLimit;

  /// Returns the display name for [studentId], defaulting missing records to
  /// `'Unknown user'`.
  String studentDisplayName(String studentId) {
    final trimmed = studentId.trim();
    if (trimmed.isEmpty) {
      return 'Unknown user';
    }
    final resolved = _resolvedStudentNames[trimmed]?.trim();
    if (resolved != null && resolved.isNotEmpty) {
      return resolved;
    }
    final initial = _initialStudentNames[trimmed]?.trim();
    if (initial != null && initial.isNotEmpty) {
      return initial;
    }
    return 'Unknown user';
  }

  List<Booking> get upcomingStudentBookings =>
      partitionStudentBookings(_studentBookings, now: _clock()).upcoming;

  List<Booking> get pastStudentBookings =>
      partitionStudentBookings(_studentBookings, now: _clock()).past;

  /// Classifies [bookings] into upcoming and past lists using UTC instants.
  static ({List<Booking> upcoming, List<Booking> past})
  partitionStudentBookings(Iterable<Booking> bookings, {DateTime? now}) {
    final nowUtc = (now ?? DateTime.now()).toUtc();
    final upcoming = <Booking>[];
    final past = <Booking>[];

    for (final booking in bookings) {
      final isUpcoming =
          booking.status == BookingStatus.upcoming &&
          booking.endAt.toUtc().isAfter(nowUtc);
      if (isUpcoming) {
        upcoming.add(booking);
      } else {
        past.add(booking);
      }
    }

    upcoming.sort((a, b) => a.startAt.toUtc().compareTo(b.startAt.toUtc()));
    past.sort((a, b) => b.startAt.toUtc().compareTo(a.startAt.toUtc()));

    return (
      upcoming: List<Booking>.unmodifiable(upcoming),
      past: List<Booking>.unmodifiable(past),
    );
  }

  void watchStudentBookings(String studentId) {
    if (_isDisposed) return;
    final trimmedId = studentId.trim();
    if (trimmedId.isEmpty) {
      _clearStudentStreamState();
      _notify();
      return;
    }

    if (_watchedStudentId != trimmedId) {
      _watchedStudentId = trimmedId;
      _studentBookingLimit = defaultPageSize;
      _studentBookings = const [];
    }

    _subscribeStudentBookings(trimmedId, resetLoading: true);
  }

  Future<void> loadMoreStudentBookings() async {
    if (_isDisposed) return;
    final studentId = _watchedStudentId;
    if (studentId == null ||
        _isLoadingMoreStudentBookings ||
        !hasMoreStudentBookings) {
      return;
    }

    _studentBookingLimit += defaultPageSize;
    _isLoadingMoreStudentBookings = true;
    _notify();
    _subscribeStudentBookings(studentId, resetLoading: false);
  }

  void retryStudentBookings() {
    if (_isDisposed) return;
    final studentId = _watchedStudentId;
    if (studentId == null || studentId.isEmpty) {
      return;
    }
    _subscribeStudentBookings(studentId, resetLoading: true);
  }

  void _subscribeStudentBookings(
    String studentId, {
    required bool resetLoading,
  }) {
    if (_isDisposed) return;
    unawaited(_studentBookingsSubscription?.cancel());
    if (resetLoading) {
      _isStudentBookingsLoading = true;
    }
    _studentBookingsError = null;
    _isStudentBookingsOffline = false;
    _notify();

    _studentBookingsSubscription = _repository
        .watchBookingsForStudent(studentId, limit: _studentBookingLimit)
        .listen(
          (bookings) {
            if (_isDisposed || _watchedStudentId != studentId) return;
            _studentBookings = List<Booking>.unmodifiable(
              bookings.where((booking) => booking.studentId == studentId),
            );
            _isStudentBookingsLoading = false;
            _isLoadingMoreStudentBookings = false;
            _studentBookingsError = null;
            _isStudentBookingsOffline = false;
            _notify();
          },
          onError: (Object error) {
            if (_isDisposed || _watchedStudentId != studentId) return;
            final classified = _classifyStreamError(error);
            _isStudentBookingsOffline = classified.isOffline;
            _studentBookingsError = classified.message;
            _isStudentBookingsLoading = false;
            _isLoadingMoreStudentBookings = false;
            _notify();
          },
        );
  }

  void watchTutorBookings(
    String tutorId, {
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    if (_isDisposed) return;
    final trimmedId = tutorId.trim();
    if (trimmedId.isEmpty) {
      _clearTutorStreamState();
      _notify();
      return;
    }

    final startUtc = rangeStart.toUtc();
    final endUtc = rangeEnd.toUtc();
    if (_watchedTutorId != trimmedId ||
        _tutorRangeStartUtc != startUtc ||
        _tutorRangeEndUtc != endUtc) {
      _watchedTutorId = trimmedId;
      _tutorRangeStartUtc = startUtc;
      _tutorRangeEndUtc = endUtc;
      _tutorBookingLimit = defaultPageSize;
      _tutorBookings = const [];
    }

    _subscribeTutorBookings(trimmedId, resetLoading: true);
  }

  Future<void> loadMoreTutorBookings() async {
    if (_isDisposed) return;
    final tutorId = _watchedTutorId;
    if (tutorId == null ||
        _isLoadingMoreTutorBookings ||
        !hasMoreTutorBookings) {
      return;
    }

    _tutorBookingLimit += defaultPageSize;
    _isLoadingMoreTutorBookings = true;
    _notify();
    _subscribeTutorBookings(tutorId, resetLoading: false);
  }

  void retryTutorBookings() {
    if (_isDisposed) return;
    final tutorId = _watchedTutorId;
    if (tutorId == null || tutorId.isEmpty) {
      return;
    }
    _subscribeTutorBookings(tutorId, resetLoading: true);
  }

  void _subscribeTutorBookings(String tutorId, {required bool resetLoading}) {
    if (_isDisposed) return;
    final rangeStartUtc = _tutorRangeStartUtc;
    final rangeEndUtc = _tutorRangeEndUtc;
    unawaited(_tutorBookingsSubscription?.cancel());
    if (resetLoading) {
      _isTutorBookingsLoading = true;
    }
    _tutorBookingsError = null;
    _isTutorBookingsOffline = false;
    _notify();

    _tutorBookingsSubscription = _repository
        .watchBookingsForTutor(
          tutorId,
          rangeStartUtc: rangeStartUtc,
          rangeEndUtc: rangeEndUtc,
          limit: _tutorBookingLimit,
        )
        .listen(
          (bookings) {
            if (_isDisposed ||
                _watchedTutorId != tutorId ||
                _tutorRangeStartUtc != rangeStartUtc ||
                _tutorRangeEndUtc != rangeEndUtc) {
              return;
            }
            _tutorBookings = List<Booking>.unmodifiable(
              bookings.where((booking) {
                if (booking.tutorId != tutorId) return false;
                final start = booking.startAt.toUtc();
                if (rangeStartUtc != null && start.isBefore(rangeStartUtc)) {
                  return false;
                }
                if (rangeEndUtc != null && !start.isBefore(rangeEndUtc)) {
                  return false;
                }
                return true;
              }),
            );
            _isTutorBookingsLoading = false;
            _isLoadingMoreTutorBookings = false;
            _tutorBookingsError = null;
            _isTutorBookingsOffline = false;
            _notify();
            unawaited(_resolveMissingStudentNames(_tutorBookings, tutorId));
          },
          onError: (Object error) {
            if (_isDisposed ||
                _watchedTutorId != tutorId ||
                _tutorRangeStartUtc != rangeStartUtc ||
                _tutorRangeEndUtc != rangeEndUtc) {
              return;
            }
            final classified = _classifyStreamError(error);
            _isTutorBookingsOffline = classified.isOffline;
            _tutorBookingsError = classified.message;
            _isTutorBookingsLoading = false;
            _isLoadingMoreTutorBookings = false;
            _notify();
          },
        );
  }

  Future<void> _resolveMissingStudentNames(
    List<Booking> bookings,
    String tutorId,
  ) async {
    final lookup = studentNameLookup;
    if (lookup == null || bookings.isEmpty || _isDisposed) {
      return;
    }
    final missingIds = bookings
        .map((booking) => booking.studentId.trim())
        .where(
          (id) =>
              id.isNotEmpty &&
              !_resolvedStudentNames.containsKey(id) &&
              !_initialStudentNames.containsKey(id),
        )
        .toSet();
    if (missingIds.isEmpty) {
      return;
    }

    try {
      final fetched = await lookup(missingIds);
      if (_isDisposed || _watchedTutorId != tutorId) return;
      var changed = false;
      for (final id in missingIds) {
        final raw = fetched[id]?.trim();
        final resolved = (raw == null || raw.isEmpty) ? 'Unknown user' : raw;
        if (_resolvedStudentNames[id] != resolved) {
          _resolvedStudentNames[id] = resolved;
          changed = true;
        }
      }
      if (changed) {
        _notify();
      }
    } catch (_) {
      // Missing/failed lookup safely falls back to 'Unknown user'.
    }
  }

  static ({bool isOffline, String message}) _classifyStreamError(Object error) {
    final formatted = error.toString().replaceFirst('Bad state: ', '');
    final lower = formatted.toLowerCase();
    final isOffline =
        lower.contains('offline') ||
        lower.contains('network') ||
        lower.contains('unavailable') ||
        lower.contains('socket');
    return (
      isOffline: isOffline,
      message: isOffline
          ? 'You are currently offline. Check your connection and try again.'
          : formatted,
    );
  }

  void _clearStudentStreamState() {
    unawaited(_studentBookingsSubscription?.cancel());
    _studentBookingsSubscription = null;
    _watchedStudentId = null;
    _studentBookingLimit = defaultPageSize;
    _studentBookings = const [];
    _isStudentBookingsLoading = false;
    _isLoadingMoreStudentBookings = false;
    _studentBookingsError = null;
    _isStudentBookingsOffline = false;
  }

  void _clearTutorStreamState() {
    unawaited(_tutorBookingsSubscription?.cancel());
    _tutorBookingsSubscription = null;
    _watchedTutorId = null;
    _tutorRangeStartUtc = null;
    _tutorRangeEndUtc = null;
    _tutorBookingLimit = defaultPageSize;
    _tutorBookings = const [];
    _isTutorBookingsLoading = false;
    _isLoadingMoreTutorBookings = false;
    _tutorBookingsError = null;
    _isTutorBookingsOffline = false;
    _resolvedStudentNames.clear();
  }

  void reset() {
    isLoading = false;
    errorMessage = null;
    _clearStudentStreamState();
    _clearTutorStreamState();
    _notify();
  }

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_studentBookingsSubscription?.cancel());
    _studentBookingsSubscription = null;
    unawaited(_tutorBookingsSubscription?.cancel());
    _tutorBookingsSubscription = null;
    super.dispose();
  }

  Future<List<Booking>> getBookingHistory(String bookingId) {
    return _repository.getBookingHistory(bookingId);
  }

  Future<List<Booking>> getBookingsForStudent(String studentId) {
    return _repository.getBookingsForStudent(studentId);
  }

  Future<List<Booking>> getBookingsForTutor(String tutorId) {
    return _repository.getBookingsForTutor(tutorId);
  }

  Future<List<BookingEvent>> getBookingEvents(String bookingId) {
    return _repository.getBookingEvents(bookingId);
  }

  Future<Booking?> getBookingById(String bookingId) {
    return _repository.getBookingById(bookingId);
  }

  Future<Booking?> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) {
    return _run(
      () => _service.createBooking(
        studentId: studentId,
        tutorId: tutorId,
        startAt: startAt,
        subject: subject,
        note: note,
      ),
    );
  }

  Future<void> cancelByStudent({
    required String bookingId,
    required String studentId,
    String? reason,
  }) {
    return _run(
      () => _service.cancelByStudent(
        bookingId: bookingId,
        studentId: studentId,
        reason: reason,
      ),
    );
  }

  Future<void> cancelByTutor({
    required String bookingId,
    required String tutorId,
    required String reason,
  }) {
    return _run(
      () => _service.cancelByTutor(
        bookingId: bookingId,
        tutorId: tutorId,
        reason: reason,
      ),
    );
  }

  Future<Booking?> reschedule({
    required String bookingId,
    required String studentId,
    required DateTime replacementStartAt,
  }) {
    return _run(
      () => _service.reschedule(
        bookingId: bookingId,
        studentId: studentId,
        replacementStartAt: replacementStartAt,
      ),
    );
  }

  Future<void> markCompleted({
    required String bookingId,
    required String tutorId,
  }) {
    return _run(
      () => _service.markCompleted(bookingId: bookingId, tutorId: tutorId),
    );
  }

  Future<void> markNoShow({
    required String bookingId,
    required String tutorId,
    required String reason,
  }) {
    return _run(
      () => _service.markNoShow(
        bookingId: bookingId,
        tutorId: tutorId,
        reason: reason,
      ),
    );
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      return await action();
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Bad state: ', '');
      rethrow;
    } finally {
      isLoading = false;
      _notify();
    }
  }
}
