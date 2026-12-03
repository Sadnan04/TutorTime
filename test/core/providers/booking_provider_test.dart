import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';

void main() {
  group('BookingProvider', () {
    late InMemoryBookingRepository bookingRepository;
    late BookingProvider provider;

    late Future<void> providerTestSetup;

    setUp(() {
      bookingRepository = InMemoryBookingRepository();
      final availabilityRepository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [
          WeeklyAvailability(
            tutorId: 'tutor-1',
            dayOfWeek: DateTime.wednesday,
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 660),
            ],
            timeZoneId: 'Asia/Dhaka',
          ),
        ],
      );
      final tutorRepository = InMemoryTutorRepository();
      final now = DateTime.utc(2026, 12, 2);

      provider = BookingProvider(
        bookingRepository: bookingRepository,
        bookingService: BookingService(
          bookingRepository: bookingRepository,
          availabilityRepository: availabilityRepository,
          tutorRepository: tutorRepository,
          tutorNames: const {'tutor-1': 'Tutor One'},
          clock: () => now,
        ),
      );

      providerTestSetup = tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-1',
          subjects: ['Mathematics'],
          biography: 'Tutor',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        ),
      );
    });

    tearDown(() {
      provider.dispose();
    });

    test('exposes loading state and notifies listeners', () async {
      await providerTestSetup;
      var notifications = 0;
      provider.addListener(() => notifications++);

      final result = await provider.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 12, 2, 3),
      );

      expect(result, isNotNull);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(notifications, 2);
    });

    test('exposes operation errors and resets loading state', () async {
      await providerTestSetup;

      await expectLater(
        provider.createBooking(
          studentId: 'student-1',
          tutorId: 'missing-tutor',
          startAt: DateTime.utc(2026, 12, 2, 3),
        ),
        throwsA(isA<StateError>()),
      );

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNotNull);
    });

    test('exposes booking state through repository-backed reads', () async {
      await providerTestSetup;

      final booking = Booking(
        id: 'booking-1',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Mathematics',
        startAt: DateTime.utc(2026, 12, 2, 3),
        endAt: DateTime.utc(2026, 12, 2, 4),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      await bookingRepository.saveChanges(bookings: [booking], events: []);

      expect(await provider.getBookingsForStudent('student-1'), [booking]);
      expect(await provider.getBookingById('booking-1'), booking);
    });

    test('watches student bookings live, partitions UTC instants, paginates, and clears on reset', () async {
      await providerTestSetup;

      final upcomingEarlier = Booking(
        id: 'b-upcoming-early',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Math',
        startAt: DateTime.utc(2026, 12, 2, 4),
        endAt: DateTime.utc(2026, 12, 2, 5),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      final endedUpcoming = Booking(
        id: 'b-ended-upcoming',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Physics',
        startAt: DateTime.utc(2026, 12, 1, 22),
        endAt: DateTime.utc(2026, 12, 1, 23),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      final cancelledFuture = Booking(
        id: 'b-cancelled',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Chemistry',
        startAt: DateTime.utc(2026, 12, 5, 4),
        endAt: DateTime.utc(2026, 12, 5, 5),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.cancelled,
      );
      final otherStudentBooking = Booking(
        id: 'b-other',
        studentId: 'student-2',
        tutorId: 'tutor-1',
        subject: 'English',
        startAt: DateTime.utc(2026, 12, 3, 4),
        endAt: DateTime.utc(2026, 12, 3, 5),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );

      await bookingRepository.saveChanges(
        bookings: [
          upcomingEarlier,
          endedUpcoming,
          cancelledFuture,
          otherStudentBooking,
        ],
        events: const [],
      );

      provider.watchStudentBookings('student-1');
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.studentBookings.map((b) => b.id),
        containsAll(['b-upcoming-early', 'b-ended-upcoming', 'b-cancelled']),
      );
      expect(provider.studentBookings.any((b) => b.id == 'b-other'), isFalse);

      final partitioned = BookingProvider.partitionStudentBookings(
        provider.studentBookings,
        now: DateTime.utc(2026, 12, 2, 0),
      );
      expect(partitioned.upcoming.map((b) => b.id), ['b-upcoming-early']);
      expect(partitioned.past.map((b) => b.id), [
        'b-cancelled',
        'b-ended-upcoming',
      ]);

      provider.reset();
      expect(provider.studentBookings, isEmpty);
      expect(provider.isStudentBookingsLoading, isFalse);
      expect(provider.studentBookingLimit, BookingProvider.defaultPageSize);
    });

    test('watches tutor bookings in range, resolves student names with Unknown user fallback, and resets cleanly', () async {
      await providerTestSetup;

      final lookupProvider = BookingProvider(
        bookingRepository: bookingRepository,
        bookingService: BookingService(
          bookingRepository: bookingRepository,
          availabilityRepository: InMemoryAvailabilityRepository(),
          tutorRepository: InMemoryTutorRepository(),
          tutorNames: const {'tutor-1': 'Tutor One'},
        ),
        studentNameLookup: (ids) async => {
          for (final id in ids)
            id: id == 'student-1' ? 'Amina Rahman' : 'Unknown user',
        },
      );
      addTearDown(lookupProvider.dispose);

      final inDay = Booking(
        id: 't-day',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Math',
        startAt: DateTime.utc(2026, 12, 4, 10),
        endAt: DateTime.utc(2026, 12, 4, 11),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
        note: 'Focus on derivatives',
      );
      final missingStudent = Booking(
        id: 't-missing-student',
        studentId: 'student-404',
        tutorId: 'tutor-1',
        subject: 'Calculus',
        startAt: DateTime.utc(2026, 12, 4, 12),
        endAt: DateTime.utc(2026, 12, 4, 13),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      final otherTutor = Booking(
        id: 't-other-tutor',
        studentId: 'student-1',
        tutorId: 'tutor-2',
        subject: 'History',
        startAt: DateTime.utc(2026, 12, 4, 10),
        endAt: DateTime.utc(2026, 12, 4, 11),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor Two',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );

      await bookingRepository.saveChanges(
        bookings: [inDay, missingStudent, otherTutor],
        events: const [],
      );

      lookupProvider.watchTutorBookings(
        'tutor-1',
        rangeStart: DateTime.utc(2026, 12, 4),
        rangeEnd: DateTime.utc(2026, 12, 5),
      );
      await Future<void>.delayed(Duration.zero);

      expect(lookupProvider.tutorBookings.map((b) => b.id), [
        't-day',
        't-missing-student',
      ]);
      expect(lookupProvider.studentDisplayName('student-1'), 'Amina Rahman');
      expect(lookupProvider.studentDisplayName('student-404'), 'Unknown user');

      lookupProvider.reset();
      expect(lookupProvider.tutorBookings, isEmpty);
      expect(lookupProvider.studentDisplayName('student-1'), 'Unknown user');
    });
  });
}
