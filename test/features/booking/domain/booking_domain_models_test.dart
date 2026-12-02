import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/booking/domain/booking_slot.dart';
import 'package:tutortime/features/booking/domain/available_slot.dart';

void main() {
  group('BookingSlot', () {
    test('stores its ID and start time', () {
      final startsAt = DateTime(2026, 12, 2, 14, 30);
      final slot = BookingSlot(
        id: 'booking-1',
        startsAt: DateTime(2026, 12, 2, 14, 30),
      );

      expect(slot.id, 'booking-1');
      expect(slot.startsAt, startsAt);
    });

    test('date returns midnight of the start date', () {
      final slot = BookingSlot(
        id: 'booking-1',
        startsAt: DateTime(2026, 12, 2, 14, 30, 45),
      );

      expect(slot.date, DateTime(2026, 12, 2));
    });
  });

  group('AvailableSlot', () {
    test('stores all supplied values', () {
      final startsAt = DateTime.utc(2026, 12, 2, 10);
      final endsAt = DateTime.utc(2026, 12, 2, 11);

      final slot = AvailableSlot(
        id: 'slot-1',
        tutorId: 'tutor-1',
        startsAt: startsAt,
        endsAt: endsAt,
        timeZoneId: 'Asia/Dhaka',
      );

      expect(slot.id, 'slot-1');
      expect(slot.tutorId, 'tutor-1');
      expect(slot.startsAt, startsAt);
      expect(slot.endsAt, endsAt);
      expect(slot.timeZoneId, 'Asia/Dhaka');
    });

    test('duration returns the difference between end and start', () {
      final slot = AvailableSlot(
        id: 'slot-1',
        tutorId: 'tutor-1',
        startsAt: DateTime.utc(2026, 12, 2, 10),
        endsAt: DateTime.utc(2026, 12, 2, 11, 30),
        timeZoneId: 'UTC',
      );

      expect(slot.duration, const Duration(minutes: 90));
    });

    test('UTC getters return UTC representations of both times', () {
      final slot = AvailableSlot(
        id: 'slot-1',
        tutorId: 'tutor-1',
        startsAt: DateTime(2026, 12, 2, 16),
        endsAt: DateTime(2026, 12, 2, 17),
        timeZoneId: 'Asia/Dhaka',
      );

      expect(slot.startsAtUtc, slot.startsAt.toUtc());
      expect(slot.endsAtUtc, slot.endsAt.toUtc());
      expect(slot.startsAtUtc.isUtc, isTrue);
      expect(slot.endsAtUtc.isUtc, isTrue);
    });
  });
}
