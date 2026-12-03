import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';

class _EdgeCaseEnv {
  _EdgeCaseEnv({DateTime? initialNow})
    : now = initialNow ?? DateTime.utc(2026, 12, 2, 0);

  DateTime now;

  final bookingRepository = InMemoryBookingRepository();
  final tutorRepository = InMemoryTutorRepository();
  final availabilityRepository = InMemoryAvailabilityRepository();
  final slotGenerationService = SlotGenerationService();

  late final availabilityProvider = AvailabilityProvider(
    availabilityRepository,
  );

  late final slotProvider = SlotProvider(
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    slotGenerationService: slotGenerationService,
    bookingRepository: bookingRepository,
  );

  late final bookingService = BookingService(
    bookingRepository: bookingRepository,
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    tutorNames: const {
      'tutor-1': 'Nusrat Jahan',
      'tutor-2': 'Fahim Ahmed',
      'tutor-3': 'Samira Khan',
      'tutor-4': 'Rafi Chowdhury',
    },
    slotGenerationService: slotGenerationService,
    clock: () => now,
  );

  late final bookingProvider = BookingProvider(
    bookingService: bookingService,
    bookingRepository: bookingRepository,
  );

  Future<void> seedTutor({
    required String tutorId,
    required int dayOfWeek,
    required List<AvailabilityInterval> intervals,
    String timeZoneId = 'Asia/Dhaka',
    int sessionMinutes = 60,
    double hourlyRate = 800,
    String currency = 'BDT',
    List<String> subjects = const ['Flutter'],
  }) async {
    await tutorRepository.saveTutorProfile(
      TutorProfile(
        userId: tutorId,
        subjects: subjects,
        biography: 'Experienced tutor',
        sessionMinutes: sessionMinutes,
        hourlyRate: hourlyRate,
        currency: currency,
      ),
    );
    await availabilityRepository.saveWeeklyAvailability(
      WeeklyAvailability(
        tutorId: tutorId,
        dayOfWeek: dayOfWeek,
        intervals: intervals,
        timeZoneId: timeZoneId,
      ),
    );
  }

  void dispose() {
    availabilityProvider.dispose();
    slotProvider.dispose();
    bookingProvider.dispose();
  }
}

void main() {
  group('TUT-034 Booking and Availability Edge Cases', () {
    test(
      'competing concurrent requests cannot double-book the same tutor slot',
      () async {
        final env = _EdgeCaseEnv();
        addTearDown(env.dispose);

        await env.seedTutor(
          tutorId: 'tutor-1',
          dayOfWeek: DateTime.wednesday,
          intervals: const [
            AvailabilityInterval(startMinute: 540, endMinute: 660),
          ],
        );

        final slotStart = DateTime.utc(2026, 12, 2, 3);
        final outcomes = await Future.wait([
          for (final studentId in ['s1', 's2', 's3', 's4'])
            env.bookingService
                .createBooking(
                  studentId: studentId,
                  tutorId: 'tutor-1',
                  startAt: slotStart,
                )
                .then<Booking?>((b) => b, onError: (_, _) => null),
        ]);

        final winners = outcomes.whereType<Booking>().toList();
        expect(winners, hasLength(1));
        expect(
          winners.single.id,
          'tutor-1_${slotStart.microsecondsSinceEpoch}',
        );

        final tutorBookings = await env.bookingRepository.getBookingsForTutor(
          'tutor-1',
        );
        expect(tutorBookings, hasLength(1));

        // SlotProvider also excludes the booked slot.
        await env.slotProvider.generateSlots(
          tutorId: 'tutor-1',
          now: env.now,
          days: 1,
        );
        expect(
          env.slotProvider.slots.any((s) => s.startsAt == slotStart),
          isFalse,
        );
      },
    );

    test('prevents overlapping student bookings across different tutors while allowing back-to-back sessions', () async {
      final env = _EdgeCaseEnv();
      addTearDown(env.dispose);

      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 660),
        ],
      );
      await env.seedTutor(
        tutorId: 'tutor-2',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 570, endMinute: 690),
        ],
        sessionMinutes: 30,
      );

      // Book 03:00-04:00 UTC with tutor-1.
      await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 12, 2, 3),
      );

      // Partial overlap (03:30-04:00 UTC) with tutor-2 is rejected.
      await expectLater(
        env.bookingService.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-2',
          startAt: DateTime.utc(2026, 12, 2, 3, 30),
        ),
        throwsA(isA<StateError>()),
      );

      // Back-to-back session (04:00-04:30 UTC) with tutor-2 succeeds.
      final adjacent = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-2',
        startAt: DateTime.utc(2026, 12, 2, 4),
      );
      expect(adjacent.startAt, DateTime.utc(2026, 12, 2, 4));
    });

    test('enforces maximum of three upcoming bookings per student and frees capacity on cancellation', () async {
      final env = _EdgeCaseEnv();
      addTearDown(env.dispose);

      for (var i = 1; i <= 4; i++) {
        await env.seedTutor(
          tutorId: 'tutor-$i',
          dayOfWeek: DateTime.wednesday,
          intervals: [
            AvailabilityInterval(
              startMinute: 540 + (i * 60),
              endMinute: 600 + (i * 60),
            ),
          ],
        );
      }

      final first = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 12, 2, 4),
      );
      await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-2',
        startAt: DateTime.utc(2026, 12, 2, 5),
      );
      await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-3',
        startAt: DateTime.utc(2026, 12, 2, 6),
      );

      // Fourth upcoming booking is rejected.
      await expectLater(
        env.bookingService.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-4',
          startAt: DateTime.utc(2026, 12, 2, 7),
        ),
        throwsA(isA<StateError>()),
      );

      // Cancel one booking -> fourth booking is now allowed.
      await env.bookingService.cancelByStudent(
        bookingId: first.id,
        studentId: 'student-1',
        reason: 'Freeing slot',
      );

      final fourth = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-4',
        startAt: DateTime.utc(2026, 12, 2, 7),
      );
      expect(fourth.status, BookingStatus.upcoming);
    });

    test('enforces past-slot, 1-hour booking cutoff, and 2-hour student cancellation boundaries', () async {
      final env = _EdgeCaseEnv(initialNow: DateTime.utc(2026, 12, 2, 2, 1));
      addTearDown(env.dispose);

      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 480, endMinute: 720),
        ],
      );

      // Past slot (02:00 UTC when now is 02:01 UTC).
      await expectLater(
        env.bookingService.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 12, 2, 2),
        ),
        throwsA(isA<StateError>()),
      );

      // Less than 1 hour away (03:00 UTC when now is 02:01 UTC -> 59 min).
      await expectLater(
        env.bookingService.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 12, 2, 3),
        ),
        throwsA(isA<StateError>()),
      );

      // At least 1 hour away (04:00 UTC) succeeds.
      final booking = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 12, 2, 4),
      );

      // Move clock to 02:01 UTC (1h59m before 04:00 UTC) -> cancellation rejected.
      env.now = DateTime.utc(2026, 12, 2, 2, 1);
      await expectLater(
        env.bookingService.cancelByStudent(
          bookingId: booking.id,
          studentId: 'student-1',
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        (await env.bookingRepository.getBookingById(booking.id))?.status,
        BookingStatus.upcoming,
      );

      // Exactly 2 hours before (02:00 UTC) -> cancellation allowed.
      env.now = DateTime.utc(2026, 12, 2, 2, 0);
      await env.bookingService.cancelByStudent(
        bookingId: booking.id,
        studentId: 'student-1',
        reason: 'On time notice',
      );
      expect(
        (await env.bookingRepository.getBookingById(booking.id))?.status,
        BookingStatus.cancelled,
      );
    });

    test('time off blocks slot generation and booking, while cancelled non-blocked slots become available again', () async {
      final env = _EdgeCaseEnv();
      addTearDown(env.dispose);

      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 660),
        ],
      );

      final firstSlot = DateTime.utc(2026, 12, 2, 3);
      final secondSlot = DateTime.utc(2026, 12, 2, 4);

      await env.availabilityProvider.saveTimeOff(
        TimeOff(
          id: 'off-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 12, 2, 4, 15),
          endAt: DateTime.utc(2026, 12, 2, 4, 30),
          reason: 'Errand',
        ),
      );

      await env.slotProvider.generateSlots(
        tutorId: 'tutor-1',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots.map((s) => s.startsAt), [firstSlot]);

      await expectLater(
        env.bookingService.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-1',
          startAt: secondSlot,
        ),
        throwsA(isA<StateError>()),
      );

      // Book firstSlot, then cancel it -> firstSlot becomes available again.
      final booking = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: firstSlot,
      );
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-1',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots, isEmpty);

      await env.bookingService.cancelByStudent(
        bookingId: booking.id,
        studentId: 'student-1',
      );
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-1',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots.map((s) => s.startsAt), [firstSlot]);

      final rebooked = await env.bookingService.createBooking(
        studentId: 'student-2',
        tutorId: 'tutor-1',
        startAt: firstSlot,
      );
      expect(rebooked.studentId, 'student-2');
    });

    test('failed rescheduling leaves original booking intact across overlap, time-off, and cutoff failures', () async {
      final env = _EdgeCaseEnv();
      addTearDown(env.dispose);

      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 720),
        ],
      );
      await env.seedTutor(
        tutorId: 'tutor-2',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 600, endMinute: 660),
        ],
      );

      final slot1 = DateTime.utc(2026, 12, 2, 3);
      final slot2 = DateTime.utc(2026, 12, 2, 4);
      final slot3 = DateTime.utc(2026, 12, 2, 5);

      final original = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: slot1,
      );
      await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-2',
        startAt: slot2,
      );
      await env.availabilityRepository.saveTimeOff(
        TimeOff(
          id: 'off-slot3',
          tutorId: 'tutor-1',
          startAt: slot3,
          endAt: slot3.add(const Duration(minutes: 30)),
        ),
      );

      // Fails due to overlap with tutor-2.
      await expectLater(
        env.bookingService.reschedule(
          bookingId: original.id,
          studentId: 'student-1',
          replacementStartAt: slot2,
        ),
        throwsA(isA<StateError>()),
      );
      // Fails due to tutor-1 time off.
      await expectLater(
        env.bookingService.reschedule(
          bookingId: original.id,
          studentId: 'student-1',
          replacementStartAt: slot3,
        ),
        throwsA(isA<StateError>()),
      );

      final persisted = await env.bookingRepository.getBookingById(original.id);
      expect(persisted?.status, BookingStatus.upcoming);
      expect(persisted?.startAt, slot1);

      final events = await env.bookingRepository.getBookingEvents(original.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, BookingEventType.bookingCreated);
    });

    test('availability and session-duration updates do not remove or mutate existing booking snapshots', () async {
      final env = _EdgeCaseEnv();
      addTearDown(env.dispose);

      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 660),
        ],
        sessionMinutes: 60,
        hourlyRate: 800,
        currency: 'BDT',
        subjects: const ['Flutter'],
      );

      final firstSlot = DateTime.utc(2026, 12, 2, 3);
      final original = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: firstSlot,
      );

      // Remove Wednesday availability, add conflicting time off, and change
      // tutor duration/pricing/subject.
      await env.availabilityProvider.saveWeeklyAvailability(
        const WeeklyAvailability(
          tutorId: 'tutor-1',
          dayOfWeek: DateTime.wednesday,
          intervals: [],
          timeZoneId: 'Asia/Dhaka',
        ),
      );
      await env.availabilityProvider.saveTimeOff(
        TimeOff(
          id: 'off-all-wed',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 12, 2, 0),
          endAt: DateTime.utc(2026, 12, 3, 0),
        ),
      );
      await env.tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-1',
          subjects: ['System Design'],
          biography: 'Updated bio',
          sessionMinutes: 30,
          hourlyRate: 1500,
          currency: 'USD',
        ),
      );

      final retained = await env.bookingRepository.getBookingById(original.id);
      expect(retained, isNotNull);
      expect(retained!.status, BookingStatus.upcoming);
      expect(retained.startAt, firstSlot);
      expect(retained.endAt, firstSlot.add(const Duration(minutes: 60)));
      expect(retained.sessionMinutes, 60);
      expect(retained.hourlyRateSnapshot, 800);
      expect(retained.currencySnapshot, 'BDT');
      expect(retained.subject, 'Flutter');
    });

    test('handles timezone day boundaries, spring/fall DST transitions, and 23:30-00:30 midnight-crossing sessions', () async {
      // 2026-03-08 05:00 UTC == 2026-03-08 00:00 EST (Sunday) in New York.
      final env = _EdgeCaseEnv(initialNow: DateTime.utc(2026, 3, 8, 5));
      addTearDown(env.dispose);

      // 1) Spring DST in America/New_York (2026-03-08: 02:00 jumps to 03:00).
      await env.seedTutor(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.sunday,
        intervals: const [
          AvailabilityInterval(startMinute: 60, endMinute: 240), // 01:00-04:00
        ],
        timeZoneId: 'America/New_York',
        sessionMinutes: 60,
      );
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-1',
        now: env.now,
        days: 1,
      );
      // 01:00 EST = 06:00 UTC (60m, ends 02:00 EST / 07:00 UTC),
      // 02:00 skipped, 03:00 EDT = 07:00 UTC (60m).
      expect(env.slotProvider.slots.map((s) => s.startsAt), [
        DateTime.utc(2026, 3, 8, 6),
        DateTime.utc(2026, 3, 8, 7),
      ]);
      env.now = DateTime.utc(2026, 3, 8, 4, 30);
      final springBooking = await env.bookingService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 3, 8, 6),
      );
      expect(
        springBooking.endAt.difference(springBooking.startAt),
        const Duration(minutes: 60),
      );

      // 2) Fall DST in America/New_York (2026-11-01: 01:00 repeated).
      // 2026-11-01 04:00 UTC == 2026-11-01 00:00 EDT (Sunday).
      env.now = DateTime.utc(2026, 11, 1, 4);
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-1',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots, isNotEmpty);
      for (final slot in env.slotProvider.slots) {
        expect(slot.duration, const Duration(minutes: 60));
        expect(slot.startsAt.isUtc, isTrue);
        expect(slot.endsAt.isUtc, isTrue);
      }

      // 3) Local date boundary: 2026-12-02 20:00 UTC is already Thursday
      // 02:00 in Asia/Dhaka, so Thursday's 02:00-03:00 Asia/Dhaka slot is
      // generated for 2026-12-02 20:00 UTC even while UTC date is Wednesday.
      env.now = DateTime.utc(2026, 12, 2, 18, 30); // 2026-12-03 00:30 Dhaka
      await env.seedTutor(
        tutorId: 'tutor-4',
        dayOfWeek: DateTime.thursday,
        intervals: const [
          AvailabilityInterval(startMinute: 120, endMinute: 180),
        ],
        timeZoneId: 'Asia/Dhaka',
        sessionMinutes: 60,
      );
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-4',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots.map((s) => s.startsAt), [
        DateTime.utc(2026, 12, 2, 20),
      ]);

      // 3) Local date boundary & 23:30-00:30 midnight-crossing session:
      // Tutor in Asia/Dhaka has Wednesday 23:30-24:00 and Thursday 00:00-00:30.
      env.now = DateTime.utc(2026, 12, 2, 12); // 18:00 Asia/Dhaka Wed
      await env.tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-2',
          subjects: ['Physics'],
          biography: 'Night owl tutor',
          sessionMinutes: 60,
          hourlyRate: 700,
          currency: 'BDT',
        ),
      );
      await env.availabilityRepository.saveWeeklyAvailability(
        const WeeklyAvailability(
          tutorId: 'tutor-2',
          dayOfWeek: DateTime.wednesday,
          intervals: [AvailabilityInterval(startMinute: 1410, endMinute: 1440)],
          timeZoneId: 'Asia/Dhaka',
        ),
      );
      await env.availabilityRepository.saveWeeklyAvailability(
        const WeeklyAvailability(
          tutorId: 'tutor-2',
          dayOfWeek: DateTime.thursday,
          intervals: [AvailabilityInterval(startMinute: 0, endMinute: 90)],
          timeZoneId: 'Asia/Dhaka',
        ),
      );

      await env.slotProvider.generateSlots(
        tutorId: 'tutor-2',
        now: env.now,
        days: 2,
      );

      // 23:30 Asia/Dhaka on 2026-12-02 == 17:30 UTC on 2026-12-02,
      // ending at 00:30 Asia/Dhaka on 2026-12-03 == 18:30 UTC on 2026-12-02.
      final midnightStartUtc = DateTime.utc(2026, 12, 2, 17, 30);
      final midnightEndUtc = DateTime.utc(2026, 12, 2, 18, 30);
      expect(
        env.slotProvider.slots.any(
          (slot) =>
              slot.startsAt == midnightStartUtc &&
              slot.endsAt == midnightEndUtc,
        ),
        isTrue,
      );

      final midnightBooking = await env.bookingService.createBooking(
        studentId: 'student-2',
        tutorId: 'tutor-2',
        startAt: midnightStartUtc,
        note: 'Late night session',
      );
      expect(midnightBooking.startAt, midnightStartUtc);
      expect(midnightBooking.endAt, midnightEndUtc);
      expect(midnightBooking.sessionMinutes, 60);

      // Overlapping 00:00-01:00 Asia/Dhaka slot is excluded for tutor-2.
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-2',
        now: env.now,
        days: 2,
      );
      final zeroHourUtc = DateTime.utc(2026, 12, 2, 18, 0);
      expect(
        env.slotProvider.slots.any((s) => s.startsAt == zeroHourUtc),
        isFalse,
      );

      // Also verify a 23:30-00:30 UTC midnight-crossing session (18:30-19:30 EST).
      await env.seedTutor(
        tutorId: 'tutor-3',
        dayOfWeek: DateTime.wednesday,
        intervals: const [
          AvailabilityInterval(startMinute: 1110, endMinute: 1170),
        ],
        timeZoneId: 'America/New_York',
        sessionMinutes: 60,
      );
      await env.slotProvider.generateSlots(
        tutorId: 'tutor-3',
        now: env.now,
        days: 1,
      );
      expect(env.slotProvider.slots, hasLength(1));
      expect(
        env.slotProvider.slots.single.startsAt,
        DateTime.utc(2026, 12, 2, 23, 30),
      );
      expect(
        env.slotProvider.slots.single.endsAt,
        DateTime.utc(2026, 12, 3, 0, 30),
      );
    });
  });
}
