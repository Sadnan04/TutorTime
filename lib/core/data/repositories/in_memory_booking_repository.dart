import 'dart:async';

import '../../domain/booking.dart';
import '../../domain/booking_event.dart';
import '../../domain/repositories/booking_repository.dart';

class InMemoryBookingRepository implements BookingRepository {
  InMemoryBookingRepository({
    Iterable<Booking> initialBookings = const [],
    Iterable<BookingEvent> initialEvents = const [],
  }) {
    for (final booking in initialBookings) {
      _bookings[booking.id] = booking;
    }

    for (final event in initialEvents) {
      _events[event.id] = event;
    }
  }

  final Map<String, Booking> _bookings = {};
  final Map<String, List<Booking>> _bookingHistory = {};
  final Map<String, BookingEvent> _events = {};
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    return _bookings[bookingId];
  }

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) async {
    final history = _bookingHistory[bookingId] ?? const <Booking>[];
    final current = _bookings[bookingId];
    return List.unmodifiable([...history, ?current]);
  }

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) async {
    return _studentBookingsSnapshot(studentId);
  }

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) async* {
    yield _studentBookingsSnapshot(studentId, limit: limit);
    await for (final _ in _changesController.stream) {
      yield _studentBookingsSnapshot(studentId, limit: limit);
    }
  }

  List<Booking> _studentBookingsSnapshot(String studentId, {int? limit}) {
    final trimmedId = studentId.trim();
    if (trimmedId.isEmpty) {
      return const <Booking>[];
    }
    final filtered =
        _bookings.values
            .where((booking) => booking.studentId == trimmedId)
            .toList()
          ..sort((a, b) => b.startAt.toUtc().compareTo(a.startAt.toUtc()));
    if (limit != null && limit > 0 && filtered.length > limit) {
      return List.unmodifiable(filtered.take(limit));
    }
    return List.unmodifiable(filtered);
  }

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) async {
    return _tutorBookingsSnapshot(tutorId);
  }

  @override
  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  }) async* {
    yield _tutorBookingsSnapshot(
      tutorId,
      rangeStartUtc: rangeStartUtc,
      rangeEndUtc: rangeEndUtc,
      limit: limit,
    );
    await for (final _ in _changesController.stream) {
      yield _tutorBookingsSnapshot(
        tutorId,
        rangeStartUtc: rangeStartUtc,
        rangeEndUtc: rangeEndUtc,
        limit: limit,
      );
    }
  }

  List<Booking> _tutorBookingsSnapshot(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int? limit,
  }) {
    final trimmedId = tutorId.trim();
    if (trimmedId.isEmpty) {
      return const <Booking>[];
    }
    final filtered = _bookings.values.where((booking) {
      if (booking.tutorId != trimmedId) return false;
      final startUtc = booking.startAt.toUtc();
      if (rangeStartUtc != null && startUtc.isBefore(rangeStartUtc.toUtc())) {
        return false;
      }
      if (rangeEndUtc != null && !startUtc.isBefore(rangeEndUtc.toUtc())) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => a.startAt.toUtc().compareTo(b.startAt.toUtc()));
    if (limit != null && limit > 0 && filtered.length > limit) {
      return List.unmodifiable(filtered.take(limit));
    }
    return List.unmodifiable(filtered);
  }

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) async {
    return List.unmodifiable(
      _events.values.where((event) => event.bookingId == bookingId),
    );
  }

  @override
  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  }) async {
    // Validate the complete batch before mutating either collection.
    for (final booking in bookings) {
      if (booking.id.trim().isEmpty) {
        throw ArgumentError('Booking ID cannot be empty.');
      }
    }

    for (final event in events) {
      if (event.id.trim().isEmpty) {
        throw ArgumentError('Booking event ID cannot be empty.');
      }
    }

    for (final booking in bookings) {
      final previous = _bookings[booking.id];
      if (previous != null && !identical(previous, booking)) {
        _bookingHistory.putIfAbsent(booking.id, () => []).add(previous);
      }
      _bookings[booking.id] = booking;
    }

    for (final event in events) {
      _events[event.id] = event;
    }

    if (!_changesController.isClosed) {
      _changesController.add(null);
    }
  }
}
