import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';

void main() {
  late SlotGenerationService service;

  setUp(() {
    service = SlotGenerationService();
  });

  WeeklyAvailability schedule({
    int day = DateTime.wednesday,
    int start = 540,
    int end = 660,
    String timezone = 'Asia/Dhaka',
    String tutorId = 'tutor-001',
  }) {
    return WeeklyAvailability(
      tutorId: tutorId,
      dayOfWeek: day,
      intervals: [AvailabilityInterval(startMinute: start, endMinute: end)],
      timeZoneId: timezone,
    );
  }

  List generate({
    required List<WeeklyAvailability> schedules,
    List<TimeOff> timeOffs = const [],
    int duration = 60,
    DateTime? now,
    int days = 14,
  }) {
    return service.generateSlots(
      tutorId: 'tutor-001',
      weeklyAvailability: schedules,
      timeOffs: timeOffs,
      sessionMinutes: duration,
      now: now ?? DateTime.utc(2026, 12, 2),
      days: days,
    );
  }

  group('SlotGenerationService', () {
    test('generates 60-minute slots', () {
      final slots = generate(schedules: [schedule()]);
      expect(slots, hasLength(4));
      expect(slots.first.duration, const Duration(hours: 1));
      expect(slots.last.duration, const Duration(hours: 1));
    });

    test('generates 30-minute slots', () {
      final slots = generate(schedules: [schedule()], duration: 30);
      expect(slots, hasLength(8));
      expect(
        slots.every((slot) => slot.duration == const Duration(minutes: 30)),
        isTrue,
      );
    });

    test('rejects unsupported session durations', () {
      expect(
        () => generate(schedules: [schedule()], duration: 45),
        throwsArgumentError,
      );
    });

    test('generates slots across the rolling 14-day window', () {
      final slots = generate(schedules: [schedule(start: 540, end: 600)]);
      expect(slots, hasLength(2));
      expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 3));
      expect(slots.last.startsAt, DateTime.utc(2026, 12, 9, 3));
    });

    test('excludes slots starting before the one-hour cutoff', () {
      final slots = generate(
        schedules: [schedule(start: 360, end: 540)],
        now: DateTime.utc(2026, 12, 2),
      );
      expect(
        slots.every(
          (slot) => !slot.startsAt.isBefore(DateTime.utc(2026, 12, 2, 1)),
        ),
        isTrue,
      );
      expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 1));
    });

    test('excludes slots overlapping tutor time off', () {
      final slots = generate(
        schedules: [schedule()],
        timeOffs: [
          TimeOff(
            id: 'off-001',
            tutorId: 'tutor-001',
            startAt: DateTime.utc(2026, 12, 2, 3, 30),
            endAt: DateTime.utc(2026, 12, 2, 3, 45),
          ),
        ],
        days: 1,
      );
      expect(slots, hasLength(1));
      expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 4));
    });

    test('returns UTC instants with consistent start and end times', () {
      final slots = generate(schedules: [schedule()]);
      for (final slot in slots) {
        expect(slot.startsAt.isUtc, isTrue);
        expect(slot.endsAt.isUtc, isTrue);
        expect(slot.endsAt.difference(slot.startsAt), const Duration(hours: 1));
        expect(slot.timeZoneId, 'Asia/Dhaka');
      }
    });

    test('interprets weekly availability in the tutor timezone', () {
      final slots = generate(schedules: [schedule()]);
      expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 3));
    });

    test('returns no slots when the tutor has no schedule', () {
      expect(generate(schedules: []), isEmpty);
    });

    test('rejects inconsistent tutor timezones', () {
      expect(
        () => generate(
          schedules: [
            schedule(),
            schedule(day: DateTime.thursday, timezone: 'UTC'),
          ],
        ),
        throwsArgumentError,
      );
    });

    test(
      'excludes upcoming active bookings but keeps cancelled slots open',
      () {
        final slots = service.generateSlots(
          tutorId: 'tutor-001',
          weeklyAvailability: [schedule()],
          timeOffs: const [],
          sessionMinutes: 60,
          now: DateTime.utc(2026, 12, 2),
          days: 1,
          activeBookings: [
            Booking(
              id: 'b-upcoming',
              studentId: 'student-1',
              tutorId: 'tutor-001',
              subject: 'Flutter',
              startAt: DateTime.utc(2026, 12, 2, 3),
              endAt: DateTime.utc(2026, 12, 2, 4),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Tutor',
              hourlyRateSnapshot: 800,
              currencySnapshot: 'BDT',
              status: BookingStatus.upcoming,
            ),
            Booking(
              id: 'b-cancelled',
              studentId: 'student-2',
              tutorId: 'tutor-001',
              subject: 'Flutter',
              startAt: DateTime.utc(2026, 12, 2, 4),
              endAt: DateTime.utc(2026, 12, 2, 5),
              sessionMinutes: 60,
              tutorNameSnapshot: 'Tutor',
              hourlyRateSnapshot: 800,
              currencySnapshot: 'BDT',
              status: BookingStatus.cancelled,
            ),
          ],
        );

        expect(slots, hasLength(1));
        expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 4));
      },
    );

    test('handles 23:30 to 00:30 midnight-crossing availability interval', () {
      final slots = service.generateSlots(
        tutorId: 'tutor-001',
        weeklyAvailability: [
          schedule(
            day: DateTime.wednesday,
            start: 1410, // 23:30
            end: 1470, // 00:30 next day
            timezone: 'Asia/Dhaka',
          ),
        ],
        timeOffs: const [],
        sessionMinutes: 30,
        now: DateTime.utc(2026, 12, 2, 0),
        days: 1,
      );

      expect(slots, hasLength(2));
      expect(slots.first.startsAt, DateTime.utc(2026, 12, 2, 17, 30));
      expect(slots.first.endsAt, DateTime.utc(2026, 12, 2, 18, 0));
      expect(slots.last.startsAt, DateTime.utc(2026, 12, 2, 18, 0));
      expect(slots.last.endsAt, DateTime.utc(2026, 12, 2, 18, 30));
    });
  });
}
