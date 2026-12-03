import 'package:flutter/foundation.dart';

import '../domain/booking.dart';
import '../domain/booking_event.dart';
import '../../features/booking/domain/booking_service.dart';
import '../domain/repositories/booking_repository.dart';

class BookingProvider extends ChangeNotifier {
  BookingProvider({
    required BookingService bookingService,
    required BookingRepository bookingRepository,
    this._userNameResolver,
  }) : _service = bookingService,
       _repository = bookingRepository;

  final BookingService _service;
  final BookingRepository _repository;
  final String Function(String userId)? _userNameResolver;

  bool isLoading = false;
  String? errorMessage;
  int _mutationVersion = 0;

  int get mutationVersion => _mutationVersion;

  String resolveUserName(String userId) {
    final resolved = _userNameResolver?.call(userId).trim();
    if (resolved == null || resolved.isEmpty) {
      return 'Unknown user';
    }
    return resolved;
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
    String? note,
  }) {
    return _run(
      () => _service.createBooking(
        studentId: studentId,
        tutorId: tutorId,
        startAt: startAt,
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
      final result = await action();
      _mutationVersion++;
      return result;
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Bad state: ', '');
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
