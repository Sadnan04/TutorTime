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
      await bookingRepository.saveChanges(
        bookings: [booking],
        events: [],
      );

      expect(
        await provider.getBookingsForStudent('student-1'),
        [booking],
      );
      expect(await provider.getBookingById('booking-1'), booking);
    });
  });
}


