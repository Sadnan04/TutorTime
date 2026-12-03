import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';

void main() {
  group('SlotProvider', () {
    late InMemoryAvailabilityRepository availabilityRepository;
    late InMemoryTutorRepository tutorRepository;
    late SlotProvider provider;

    const tutorId = 'tutor-001';
    final now = DateTime.utc(2026, 12, 2);

    setUp(() async {
      availabilityRepository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          WeeklyAvailability(
            tutorId: tutorId,
            dayOfWeek: DateTime.wednesday,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 720),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        ],
      );

      tutorRepository = InMemoryTutorRepository();
      await tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: tutorId,
          subjects: ['Flutter'],
          biography: 'Experienced Flutter tutor.',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );

      provider = SlotProvider(
        availabilityRepository: availabilityRepository,
        tutorRepository: tutorRepository,
        slotGenerationService: SlotGenerationService(),
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('generates slots using the tutor configured duration', () async {
      await provider.generateSlots(tutorId: tutorId, now: now);

      expect(provider.slots, hasLength(6));
      expect(
        provider.slots.every(
          (slot) => slot.duration == const Duration(minutes: 60),
        ),
        isTrue,
      );
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('excludes slots overlapping tutor time-off', () async {
      await availabilityRepository.saveTimeOff(
        TimeOff(
          id: 'time-off-001',
          tutorId: tutorId,
          startAt: DateTime.utc(2026, 12, 2, 3, 30),
          endAt: DateTime.utc(2026, 12, 2, 3, 45),
          reason: 'Personal leave',
        ),
      );

      await provider.generateSlots(tutorId: tutorId, now: now);

      expect(provider.slots, hasLength(5));
      expect(
        provider.slots.any(
          (slot) => slot.startsAt == DateTime.utc(2026, 12, 2, 3),
        ),
        isFalse,
      );
    });

    test('reports an error when tutor profile is missing', () async {
      await provider.generateSlots(tutorId: 'missing-tutor', now: now);

      expect(provider.slots, isEmpty);
      expect(provider.errorMessage, contains('Tutor profile not found'));
      expect(provider.isLoading, isFalse);
    });

    test('returns empty state when tutor has no weekly availability', () async {
      final emptyProvider = SlotProvider(
        availabilityRepository: InMemoryAvailabilityRepository(),
        tutorRepository: tutorRepository,
        slotGenerationService: SlotGenerationService(),
      );

      addTearDown(emptyProvider.dispose);

      await emptyProvider.generateSlots(tutorId: tutorId, now: now);

      expect(emptyProvider.slots, isEmpty);
      expect(emptyProvider.isEmpty, isTrue);
      expect(emptyProvider.errorMessage, isNull);
    });

    test('clears provider errors', () async {
      await provider.generateSlots(tutorId: 'missing-tutor', now: now);

      expect(provider.errorMessage, isNotNull);

      provider.clearError();

      expect(provider.errorMessage, isNull);
    });

    test('excludes active bookings and updates future slot durations without altering booked durations', () async {
      final bookedSlot = Booking(
        id: 'tutor-001_1',
        studentId: 'student-001',
        tutorId: tutorId,
        subject: 'Flutter',
        startAt: DateTime.utc(2026, 12, 2, 3),
        endAt: DateTime.utc(2026, 12, 2, 4),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      final bookingRepository = InMemoryBookingRepository(
        initialBookings: [bookedSlot],
      );

      final bookingAwareProvider = SlotProvider(
        availabilityRepository: availabilityRepository,
        tutorRepository: tutorRepository,
        bookingRepository: bookingRepository,
        slotGenerationService: SlotGenerationService(),
      );
      addTearDown(bookingAwareProvider.dispose);

      await bookingAwareProvider.generateSlots(tutorId: tutorId, now: now);
      expect(
        bookingAwareProvider.slots.any(
          (slot) => slot.startsAt == DateTime.utc(2026, 12, 2, 3),
        ),
        isFalse,
      );

      // Update tutor profile session duration from 60 to 30 minutes.
      await tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: tutorId,
          subjects: ['Flutter'],
          biography: 'Experienced Flutter tutor.',
          sessionMinutes: 30,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );

      await bookingAwareProvider.generateSlots(tutorId: tutorId, now: now);
      expect(
        bookingAwareProvider.slots.every(
          (slot) => slot.duration == const Duration(minutes: 30),
        ),
        isTrue,
      );

      // Existing booking duration remains 60 minutes.
      final existing = await bookingRepository.getBookingById(bookedSlot.id);
      expect(existing!.sessionMinutes, 60);
      expect(existing.endAt.difference(existing.startAt).inMinutes, 60);
    });
  });
}
