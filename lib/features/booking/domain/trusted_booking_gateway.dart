import '../../../core/domain/booking.dart';
import '../../../core/domain/booking_status.dart';

/// Raised when a booking slot is already held by an active booking.
class BookingConflictException extends StateError {
  BookingConflictException([super.message = 'Just booked, pick another']);
}

/// Trusted backend gateway for atomic booking lifecycle mutations.
abstract interface class TrustedBookingGateway {
  /// Creates a booking on the trusted server backend for [studentId].
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  });

  /// Cancels an upcoming booking atomically and records a cancellation event.
  Future<Booking> cancelBooking({required String bookingId, String? reason});

  /// Atomically cancels [bookingId] and books [replacementStartAt].
  Future<Booking> rescheduleBooking({
    required String bookingId,
    required DateTime replacementStartAt,
    String? note,
  });

  /// Finalizes an ended booking with status Completed or No-show.
  Future<Booking> finalizeBookingOutcome({
    required String bookingId,
    required BookingStatus status,
    String? reason,
  });
}
