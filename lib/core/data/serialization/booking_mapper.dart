import '../../domain/booking.dart';
import '../../domain/booking_status.dart';

class BookingMapper {
  const BookingMapper._();

  static Map<String, dynamic> toMap(Booking booking) {
    return {
      'id': booking.id,
      'studentId': booking.studentId,
      'tutorId': booking.tutorId,
      'subject': booking.subject,
      'startAt': booking.startAt.toUtc().toIso8601String(),
      'endAt': booking.endAt.toUtc().toIso8601String(),
      'sessionMinutes': booking.sessionMinutes,
      'tutorNameSnapshot': booking.tutorNameSnapshot,
      'hourlyRateSnapshot': booking.hourlyRateSnapshot,
      'currencySnapshot': booking.currencySnapshot,
      'status': switch (booking.status) {
        BookingStatus.upcoming => 'upcoming',
        BookingStatus.cancelled => 'cancelled',
        BookingStatus.completed => 'completed',
        BookingStatus.noShow => 'noShow',
      },
      if (booking.note != null) 'note': booking.note,
    };
  }

  static Booking fromMap(Map<String, dynamic> map) {
    final statusValue = map['status'];

    final status = switch (statusValue) {
      'upcoming' => BookingStatus.upcoming,
      'cancelled' => BookingStatus.cancelled,
      'completed' => BookingStatus.completed,
      'noShow' => BookingStatus.noShow,
      _ => throw FormatException('Unknown booking status: $statusValue'),
    };

    return Booking(
      id: map['id'] as String,
      studentId: map['studentId'] as String,
      tutorId: map['tutorId'] as String,
      subject: map['subject'] as String,
      startAt: DateTime.parse(map['startAt'] as String).toUtc(),
      endAt: DateTime.parse(map['endAt'] as String).toUtc(),
      sessionMinutes: map['sessionMinutes'] as int,
      tutorNameSnapshot: map['tutorNameSnapshot'] as String,
      hourlyRateSnapshot: (map['hourlyRateSnapshot'] as num).toDouble(),
      currencySnapshot: map['currencySnapshot'] as String,
      status: status,
      note: map['note'] as String?,
    );
  }
}
