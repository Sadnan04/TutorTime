import '../booking.dart';
import '../booking_event.dart';

abstract interface class BookingRepository {
  Future<Booking?> getBookingById(String bookingId);

  Future<List<Booking>> getBookingHistory(String bookingId);

  Future<List<Booking>> getBookingsForStudent(String studentId);

  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  });

  Future<List<Booking>> getBookingsForTutor(String tutorId);

  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  });

  Future<List<BookingEvent>> getBookingEvents(String bookingId);

  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  });
}

/// Optional read capability for privacy-preserving slot-window lookups
/// (backed by `/booked_slots` in Firestore) used by public slot availability
/// checks without querying participant-restricted `/bookings` documents.
abstract interface class BookedSlotReadRepository {
  Future<List<Booking>> getBookedSlotsForTutor(String tutorId);

  Future<Booking?> getBookedSlotById(String bookingId);
}
