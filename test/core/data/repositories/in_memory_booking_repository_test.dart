import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';

void main() {
  group('InMemoryBookingRepository', () {
    late InMemoryBookingRepository repository;

    final booking1 = Booking(
      id: 'booking-001',
      studentId: 'student-001',
      tutorId: 'tutor-001',
      subject: 'Flutter',
      startAt: DateTime.utc(2027, 1, 4, 9),
      endAt: DateTime.utc(2027, 1, 4, 10),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Nusrat Jahan',
      hourlyRateSnapshot: 800,
      currencySnapshot: 'BDT',
      status: BookingStatus.upcoming,
    );

    final booking2 = Booking(
      id: 'booking-002',
      studentId: 'student-002',
      tutorId: 'tutor-001',
      subject: 'Dart',
      startAt: DateTime.utc(2027, 1, 5, 9),
      endAt: DateTime.utc(2027, 1, 5, 10),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Nusrat Jahan',
      hourlyRateSnapshot: 800,
      currencySnapshot: 'BDT',
      status: BookingStatus.upcoming,
    );

    final booking3 = Booking(
      id: 'booking-003',
      studentId: 'student-001',
      tutorId: 'tutor-002',
      subject: 'Mathematics',
      startAt: DateTime.utc(2027, 1, 6, 9),
      endAt: DateTime.utc(2027, 1, 6, 10),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Fahim Ahmed',
      hourlyRateSnapshot: 600,
      currencySnapshot: 'BDT',
      status: BookingStatus.completed,
    );

    final event = BookingEvent(
      id: 'event-001',
      bookingId: 'booking-001',
      actorId: 'student-001',
      eventType: BookingEventType.bookingCreated,
      occurredAt: DateTime.utc(2027, 1, 1, 8),
    );

    setUp(() {
      repository = InMemoryBookingRepository(
        initialBookings: [booking1, booking2, booking3],
        initialEvents: [event],
      );
    });

    test('finds a booking by ID', () async {
      final result = await repository.getBookingById('booking-001');

      expect(result, isNotNull);
      expect(result!.subject, 'Flutter');
    });

    test('returns null for an unknown booking ID', () async {
      final result = await repository.getBookingById('unknown');

      expect(result, isNull);
    });

    test('returns bookings for the requested student', () async {
      final result = await repository.getBookingsForStudent('student-001');

      expect(result, hasLength(2));
      expect(
        result.every((booking) => booking.studentId == 'student-001'),
        isTrue,
      );
    });

    test('returns bookings for the requested tutor', () async {
      final result = await repository.getBookingsForTutor('tutor-001');

      expect(result, hasLength(2));
      expect(result.every((booking) => booking.tutorId == 'tutor-001'), isTrue);
    });

    test('returns an empty list when no bookings match', () async {
      final result = await repository.getBookingsForStudent('unknown');

      expect(result, isEmpty);
    });

    test('returns events for the requested booking', () async {
      final result = await repository.getBookingEvents('booking-001');

      expect(result, hasLength(1));
      expect(result.first.id, 'event-001');
      expect(result.first.bookingId, 'booking-001');
    });

    test('returns an empty list for a booking without events', () async {
      final result = await repository.getBookingEvents('booking-002');

      expect(result, isEmpty);
    });

    test('returns an unmodifiable student booking list', () async {
      final result = await repository.getBookingsForStudent('student-001');

      expect(() => result.clear(), throwsUnsupportedError);
    });

    test('returns an unmodifiable tutor booking list', () async {
      final result = await repository.getBookingsForTutor('tutor-001');

      expect(() => result.clear(), throwsUnsupportedError);
    });

    test('returns an unmodifiable booking event list', () async {
      final result = await repository.getBookingEvents('booking-001');

      expect(() => result.clear(), throwsUnsupportedError);
    });
  });
}
