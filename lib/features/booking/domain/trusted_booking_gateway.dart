import '../../../core/domain/booking.dart';

/// Raised when a booking slot is already held by an active booking.
class BookingConflictException extends StateError {
  BookingConflictException([super.message = 'Just booked, pick another']);
}

/// Trusted backend gateway for atomic booking creation.
abstract interface class TrustedBookingGateway {
  /// Creates a booking on the trusted server backend for [studentId].
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  });
}
