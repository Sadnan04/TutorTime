import '../booking.dart';
import '../booking_event.dart';

abstract interface class BookingRepository {
  Future<Booking?> getBookingById(String bookingId);

  Future<List<Booking>> getBookingHistory(String bookingId);

  Future<List<Booking>> getBookingsForStudent(String studentId);

  Future<List<Booking>> getBookingsForTutor(String tutorId);

  Future<List<BookingEvent>> getBookingEvents(String bookingId);

  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  });
}
