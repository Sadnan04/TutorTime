import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/booking/domain/booking_service.dart';
import '../domain/booking.dart';
import '../domain/booking_event.dart';
import '../domain/booking_status.dart';
import '../domain/repositories/booking_repository.dart';

class BookingProvider extends ChangeNotifier {
  BookingProvider({
    required BookingService bookingService,
    required BookingRepository bookingRepository,
    DateTime Function()? clock,
  }) : _service = bookingService,
       _repository = bookingRepository,
       _clock = clock ?? DateTime.now;

  static const int defaultPageSize = 30;

  final BookingService _service;
  final BookingRepository _repository;
  final DateTime Function() _clock;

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

  List<Booking> get studentBookings => _studentBookings;
  bool get isStudentBookingsLoading => _isStudentBookingsLoading;
  bool get isLoadingMoreStudentBookings => _isLoadingMoreStudentBookings;
  String? get studentBookingsError => _studentBookingsError;
  bool get isStudentBookingsOffline => _isStudentBookingsOffline;
  int get studentBookingLimit => _studentBookingLimit;
  bool get hasMoreStudentBookings =>
      _studentBookings.length >= _studentBookingLimit;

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
    final trimmedId = studentId.trim();
    if (trimmedId.isEmpty) {
      _clearStudentStreamState();
      notifyListeners();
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
    final studentId = _watchedStudentId;
    if (studentId == null ||
        _isLoadingMoreStudentBookings ||
        !hasMoreStudentBookings) {
      return;
    }

    _studentBookingLimit += defaultPageSize;
    _isLoadingMoreStudentBookings = true;
    notifyListeners();
    _subscribeStudentBookings(studentId, resetLoading: false);
  }

  void retryStudentBookings() {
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
    unawaited(_studentBookingsSubscription?.cancel());
    if (resetLoading) {
      _isStudentBookingsLoading = true;
    }
    _studentBookingsError = null;
    _isStudentBookingsOffline = false;
    notifyListeners();

    _studentBookingsSubscription = _repository
        .watchBookingsForStudent(studentId, limit: _studentBookingLimit)
        .listen(
          (bookings) {
            if (_watchedStudentId != studentId) return;
            _studentBookings = List<Booking>.unmodifiable(
              bookings.where((booking) => booking.studentId == studentId),
            );
            _isStudentBookingsLoading = false;
            _isLoadingMoreStudentBookings = false;
            _studentBookingsError = null;
            _isStudentBookingsOffline = false;
            notifyListeners();
          },
          onError: (Object error) {
            if (_watchedStudentId != studentId) return;
            final formatted = error.toString().replaceFirst('Bad state: ', '');
            final lower = formatted.toLowerCase();
            _isStudentBookingsOffline =
                lower.contains('offline') ||
                lower.contains('network') ||
                lower.contains('unavailable') ||
                lower.contains('socket');
            _studentBookingsError = _isStudentBookingsOffline
                ? 'You are currently offline. Check your connection and try again.'
                : formatted;
            _isStudentBookingsLoading = false;
            _isLoadingMoreStudentBookings = false;
            notifyListeners();
          },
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

  void reset() {
    isLoading = false;
    errorMessage = null;
    _clearStudentStreamState();
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_studentBookingsSubscription?.cancel());
    _studentBookingsSubscription = null;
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
    notifyListeners();
    try {
      return await action();
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Bad state: ', '');
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
