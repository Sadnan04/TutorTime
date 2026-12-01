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
  final Map<String, BookingEvent> _events = {};

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    return _bookings[bookingId];
  }

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) async {
    final results = _bookings.values
        .where((booking) => booking.studentId == studentId)
        .toList();

    return List.unmodifiable(results);
  }

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) async {
    final results = _bookings.values
        .where((booking) => booking.tutorId == tutorId)
        .toList();

    return List.unmodifiable(results);
  }

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) async {
    final results = _events.values
        .where((event) => event.bookingId == bookingId)
        .toList();

    return List.unmodifiable(results);
  }
}
