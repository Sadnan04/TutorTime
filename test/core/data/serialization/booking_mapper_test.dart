import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/booking_mapper.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';

void main() {
  group('BookingMapper', () {
    final booking = Booking(
      id: 'booking-1',
      studentId: 'student-1',
      tutorId: 'tutor-1',
      subject: 'Mathematics',
      startAt: DateTime.utc(2026, 12, 5, 10),
      endAt: DateTime.utc(2026, 12, 5, 11),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Tutor One',
      hourlyRateSnapshot: 750.0,
      currencySnapshot: 'BDT',
      status: BookingStatus.upcoming,
    );

    test('preserves booking data through a round trip', () {
      final map = BookingMapper.toMap(booking);
      final restored = BookingMapper.fromMap(map);

      expect(restored.id, booking.id);
      expect(restored.studentId, booking.studentId);
      expect(restored.tutorId, booking.tutorId);
      expect(restored.subject, booking.subject);
      expect(restored.sessionMinutes, booking.sessionMinutes);
      expect(restored.status, booking.status);
    });

    test('serializes timestamps as UTC ISO-8601 strings', () {
      final map = BookingMapper.toMap(booking);

      expect(map['startAt'], '2026-12-05T10:00:00.000Z');
      expect(map['endAt'], '2026-12-05T11:00:00.000Z');
    });

    test('restores timestamps as UTC DateTime values', () {
      final restored = BookingMapper.fromMap(BookingMapper.toMap(booking));

      expect(restored.startAt.isUtc, isTrue);
      expect(restored.endAt.isUtc, isTrue);
      expect(restored.startAt, booking.startAt);
      expect(restored.endAt, booking.endAt);
    });

    test('preserves booking-time snapshots', () {
      final restored = BookingMapper.fromMap(BookingMapper.toMap(booking));

      expect(restored.tutorNameSnapshot, 'Tutor One');
      expect(restored.hourlyRateSnapshot, 750.0);
      expect(restored.currencySnapshot, 'BDT');
    });

    test('serializes noShow status using a stable string', () {
      final noShowBooking = Booking(
        id: 'booking-2',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Physics',
        startAt: DateTime.utc(2026, 12, 6, 10),
        endAt: DateTime.utc(2026, 12, 6, 11),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.noShow,
      );

      final map = BookingMapper.toMap(noShowBooking);

      expect(map['status'], 'noShow');
      expect(BookingMapper.fromMap(map).status, BookingStatus.noShow);
    });

    test('rejects an unknown booking status', () {
      final map = BookingMapper.toMap(booking);
      map['status'] = 'unknown';

      expect(() => BookingMapper.fromMap(map), throwsFormatException);
    });
  });
}
