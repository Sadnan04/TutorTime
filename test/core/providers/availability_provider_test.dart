import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/availability_provider.dart';

void main() {
  group('AvailabilityProvider', () {
    late InMemoryAvailabilityRepository repository;
    late AvailabilityProvider provider;

    setUp(() {
      repository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          WeeklyAvailability(
            tutorId: 'tutor-001',
            dayOfWeek: DateTime.monday,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 720),
              AvailabilityInterval(startMinute: 840, endMinute: 1020),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        ],
        initialTimeOffs: [
          TimeOff(
            id: 'time-off-001',
            tutorId: 'tutor-001',
            startAt: DateTime.utc(2027, 1, 10),
            endAt: DateTime.utc(2027, 1, 11),
            reason: 'Personal leave',
          ),
        ],
      );

      provider = AvailabilityProvider(repository);
    });

    tearDown(() {
      provider.dispose();
    });

    test('starts with empty state', () {
      expect(provider.weeklyAvailability, isEmpty);
      expect(provider.timeOffs, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('loads weekly availability and time-offs', () async {
      await provider.loadAvailability('tutor-001');

      expect(provider.weeklyAvailability, hasLength(1));
      expect(provider.weeklyAvailability.first.intervals, hasLength(2));
      expect(provider.timeOffs, hasLength(1));
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('does not load another tutor records', () async {
      await provider.loadAvailability('tutor-002');

      expect(provider.weeklyAvailability, isEmpty);
      expect(provider.timeOffs, isEmpty);
    });

    test('saves and updates weekly availability', () async {
      final updated = WeeklyAvailability(
        tutorId: 'tutor-001',
        dayOfWeek: DateTime.monday,
        intervals: const [
          AvailabilityInterval(startMinute: 600, endMinute: 780),
        ],
        timeZoneId: 'Asia/Dhaka',
      );

      final result = await provider.saveWeeklyAvailability(updated);

      expect(result, isTrue);
      expect(provider.weeklyAvailability, hasLength(1));
      expect(
        provider.weeklyAvailability.first.intervals.first.startMinute,
        600,
      );
    });

    test('rejects overlapping weekly intervals', () async {
      final invalid = WeeklyAvailability(
        tutorId: 'tutor-001',
        dayOfWeek: DateTime.monday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 660),
          AvailabilityInterval(startMinute: 600, endMinute: 720),
        ],
        timeZoneId: 'Asia/Dhaka',
      );

      final result = await provider.saveWeeklyAvailability(invalid);

      expect(result, isFalse);
      expect(provider.errorMessage, isNotNull);
    });

    test('creates a time-off record', () async {
      final result = await provider.saveTimeOff(
        TimeOff(
          id: 'time-off-002',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 2, 1),
          endAt: DateTime.utc(2027, 2, 2),
          reason: 'Vacation',
        ),
      );

      expect(result, isTrue);
      expect(provider.timeOffs, hasLength(2));
    });

    test('updates an existing time-off record by ID', () async {
      final result = await provider.saveTimeOff(
        TimeOff(
          id: 'time-off-001',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 3, 1),
          endAt: DateTime.utc(2027, 3, 3),
          reason: 'Updated leave',
        ),
      );

      expect(result, isTrue);
      expect(provider.timeOffs, hasLength(1));
      expect(provider.timeOffs.first.reason, 'Updated leave');
    });

    test('rejects a time-off range with an invalid end', () async {
      await provider.loadAvailability('tutor-001');
      final result = await provider.saveTimeOff(
        TimeOff(
          id: 'invalid',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 2, 2),
          endAt: DateTime.utc(2027, 2, 1),
        ),
      );

      expect(result, isFalse);
      expect(provider.errorMessage, isNotNull);
      expect(provider.timeOffs, hasLength(1));
    });

    test('rejects an empty time-off ID', () async {
      final result = await provider.saveTimeOff(
        TimeOff(
          id: '',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 2, 1),
          endAt: DateTime.utc(2027, 2, 2),
        ),
      );

      expect(result, isFalse);
      expect(provider.errorMessage, isNotNull);
    });

    test('deletes a time-off record', () async {
      final result = await provider.deleteTimeOff(
        timeOffId: 'time-off-001',
        tutorId: 'tutor-001',
      );

      expect(result, isTrue);
      expect(provider.timeOffs, isEmpty);
    });

    test('clears provider errors', () async {
      await provider.saveTimeOff(
        TimeOff(
          id: '',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 2, 1),
          endAt: DateTime.utc(2027, 2, 2),
        ),
      );

      expect(provider.errorMessage, isNotNull);

      provider.clearError();

      expect(provider.errorMessage, isNull);
    });

    test('rejects invalid IANA timezone and resets isSaving', () async {
      final result = await provider.saveWeeklyAvailability(
        WeeklyAvailability(
          tutorId: 'tutor-001',
          dayOfWeek: DateTime.monday,
          intervals: const [
            AvailabilityInterval(startMinute: 540, endMinute: 660),
          ],
          timeZoneId: 'Invalid/Zone',
        ),
      );

      expect(result, isFalse);
      expect(provider.isSaving, isFalse);
      expect(provider.errorMessage, contains('IANA'));
    });

    test('editing availability does not alter existing bookings', () async {
      final bookingRepository = InMemoryBookingRepository(
        initialBookings: SeedData.bookings,
        initialEvents: SeedData.bookingEvents,
      );
      final before = await bookingRepository.getBookingsForTutor('tutor-001');

      final saved = await provider.saveWeeklyAvailability(
        WeeklyAvailability(
          tutorId: 'tutor-001',
          dayOfWeek: DateTime.monday,
          intervals: const [
            AvailabilityInterval(startMinute: 720, endMinute: 840),
          ],
          timeZoneId: 'America/New_York',
        ),
      );

      expect(saved, isTrue);
      final after = await bookingRepository.getBookingsForTutor('tutor-001');
      expect(after, hasLength(before.length));
      expect(after.first.startAt, before.first.startAt);
      expect(after.first.endAt, before.first.endAt);
      expect(after.first.status, before.first.status);
    });

    test(
      'detects overlapping active bookings and blocks conflicting time off',
      () async {
        final bookingRepository = InMemoryBookingRepository(
          initialBookings: SeedData.bookings,
          initialEvents: SeedData.bookingEvents,
        );
        final conflictAwareProvider = AvailabilityProvider(
          repository,
          bookingRepository: bookingRepository,
        );

        // booking-001 in SeedData is 2027-01-04 09:00..10:00 UTC for tutor-001.
        final conflictingTimeOff = TimeOff(
          id: 'time-off-conflict',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 1, 4),
          endAt: DateTime.utc(2027, 1, 5),
          reason: 'Conference',
        );

        final conflicts = await conflictAwareProvider.checkTimeOffConflicts(
          tutorId: 'tutor-001',
          candidateTimeOffs: [conflictingTimeOff],
        );

        expect(conflicts, hasLength(1));
        expect(conflicts.first.id, 'booking-001');
        expect(conflictAwareProvider.conflictingBookings, hasLength(1));

        final saved = await conflictAwareProvider.saveTimeOff(
          conflictingTimeOff,
        );
        expect(saved, isFalse);
        expect(conflictAwareProvider.errorMessage, contains('conflicting'));
        expect(
          (await repository.getTimeOffs('tutor-001'))
              .any((entry) => entry.id == 'time-off-conflict'),
          isFalse,
        );

        // Existing booking remains untouched.
        final booking = await bookingRepository.getBookingById('booking-001');
        expect(booking, isNotNull);
        expect(booking!.status, SeedData.bookings.first.status);

        conflictAwareProvider.dispose();
      },
    );

    test('detects overlapping active bookings and blocks conflicting time off', () async {
      final bookingRepository = InMemoryBookingRepository(
        initialBookings: SeedData.bookings,
        initialEvents: SeedData.bookingEvents,
      );
      final conflictAwareProvider = AvailabilityProvider(
        repository,
        bookingRepository: bookingRepository,
      );

      // booking-001 in SeedData is 2027-01-04 09:00..10:00 UTC for tutor-001.
      final conflictingTimeOff = TimeOff(
        id: 'time-off-conflict',
        tutorId: 'tutor-001',
        startAt: DateTime.utc(2027, 1, 4),
        endAt: DateTime.utc(2027, 1, 5),
        reason: 'Conference',
      );

      final conflicts = await conflictAwareProvider.checkTimeOffConflicts(
        tutorId: 'tutor-001',
        candidateTimeOffs: [conflictingTimeOff],
      );

      expect(conflicts, hasLength(1));
      expect(conflicts.first.id, 'booking-001');
      expect(conflictAwareProvider.conflictingBookings, hasLength(1));

      final saved = await conflictAwareProvider.saveTimeOff(conflictingTimeOff);
      expect(saved, isFalse);
      expect(conflictAwareProvider.errorMessage, contains('conflicting'));
      expect(
        (await repository.getTimeOffs('tutor-001'))
            .any((entry) => entry.id == 'time-off-conflict'),
        isFalse,
      );

      // Existing booking remains untouched.
      final booking = await bookingRepository.getBookingById('booking-001');
      expect(booking, isNotNull);
      expect(booking!.status, SeedData.bookings.first.status);

      conflictAwareProvider.dispose();
    });
  });
}
