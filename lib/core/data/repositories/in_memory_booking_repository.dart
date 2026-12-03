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

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    return _bookings[bookingId];
  }

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) async {
    final history = _bookingHistory[bookingId] ?? const <Booking>[];
    final current = _bookings[bookingId];
    return List.unmodifiable([
      ...history,
      ?current,
    ]);
  }

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) async {
    return List.unmodifiable(
      _bookings.values.where((booking) => booking.studentId == studentId),
    );
  }

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) async {
    return List.unmodifiable(
      _bookings.values.where((booking) => booking.tutorId == tutorId),
    );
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
  }
}
