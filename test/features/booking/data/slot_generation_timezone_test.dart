import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';

void main() {
  late SlotGenerationService service;

  setUp(() {
    service = SlotGenerationService();
  });

  WeeklyAvailability schedule({
    required int day,
    required int start,
    required int end,
    required String timezone,
  }) {
    return WeeklyAvailability(
      tutorId: 'tutor-001',
      dayOfWeek: day,
      intervals: [
        AvailabilityInterval(startMinute: start, endMinute: end),
      ],
      timeZoneId: timezone,
    );
  }

  group('SlotGenerationService timezone boundaries', () {
    test('skips nonexistent local times during spring DST transition', () {
      // New York jumps from 01:59 to 03:00 on 8 March 2026.
      final slots = service.generateSlots(
        tutorId: 'tutor-001',
        weeklyAvailability: [
          schedule(
            day: DateTime.sunday,
            start: 120,
            end: 240,
            timezone: 'America/New_York',
          ),
        ],
        timeOffs: const [],
        sessionMinutes: 30,
        now: DateTime.utc(2026, 3, 8, 5),
        days: 1,
      );

      expect(
        slots.every(
          (slot) => !slot.startsAt.toUtc().isBefore(
            DateTime.utc(2026, 3, 8, 7),
          ),
        ),
        isTrue,
      );
      expect(slots, isNotEmpty);
    });

    test('generates valid UTC instants during fall DST transition', () {
      // New York repeats the 01:00 hour on 1 November 2026.
      final slots = service.generateSlots(
        tutorId: 'tutor-001',
        weeklyAvailability: [
          schedule(
            day: DateTime.sunday,
            start: 60,
            end: 180,
            timezone: 'America/New_York',
          ),
        ],
        timeOffs: const [],
        sessionMinutes: 30,
        now: DateTime.utc(2026, 11, 1, 4),
        days: 1,
      );

      expect(slots, isNotEmpty);
      for (final slot in slots) {
        expect(slot.startsAt.isUtc, isTrue);
        expect(slot.endsAt.isUtc, isTrue);
        expect(
          slot.endsAt.difference(slot.startsAt),
          const Duration(minutes: 30),
        );
      }
    });

    test('handles availability ending at midnight', () {
      final slots = service.generateSlots(
        tutorId: 'tutor-001',
        weeklyAvailability: [
          schedule(
            day: DateTime.wednesday,
            start: 1380,
            end: 1440,
            timezone: 'Asia/Dhaka',
          ),
        ],
        timeOffs: const [],
        sessionMinutes: 30,
        now: DateTime.utc(2026, 12, 2, 0),
        days: 1,
      );

      expect(slots, hasLength(2));
      expect(slots.last.endsAt, DateTime.utc(2026, 12, 2, 18));
    });
  });
}
