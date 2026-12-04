import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/booking_repository.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';

class _SpyStreamBookingRepository implements BookingRepository {
  final List<StreamController<List<Booking>>> studentControllers = [];
  final List<StreamController<List<Booking>>> tutorControllers = [];
  int studentCancelCount = 0;
  int tutorCancelCount = 0;

  bool get hasActiveStudentListener =>
      studentControllers.isNotEmpty && studentControllers.last.hasListener;

  bool get hasActiveTutorListener =>
      tutorControllers.isNotEmpty && tutorControllers.last.hasListener;

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) {
    late StreamController<List<Booking>> controller;
    controller = StreamController<List<Booking>>(
      onCancel: () {
        studentCancelCount++;
      },
    );
    studentControllers.add(controller);
    return controller.stream;
  }

  @override
  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  }) {
    late StreamController<List<Booking>> controller;
    controller = StreamController<List<Booking>>(
      onCancel: () {
        tutorCancelCount++;
      },
    );
    tutorControllers.add(controller);
    return controller.stream;
  }

  Future<void> closeAll() async {
    for (final c in studentControllers) {
      if (!c.isClosed) await c.close();
    }
    for (final c in tutorControllers) {
      if (!c.isClosed) await c.close();
    }
  }

  @override
  Future<Booking?> getBookingById(String bookingId) async => null;

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) async =>
      const [];

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) async => const [];

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) async =>
      const [];

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) async => const [];

  @override
  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  }) async {}
}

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

    test(
      'owns subscriptions, surfaces stream errors safely, and cancels on reset',
      () async {
        final spyRepo = _SpyStreamBookingRepository();
        final spyProvider = BookingProvider(
          bookingRepository: spyRepo,
          bookingService: BookingService(
            bookingRepository: spyRepo,
            availabilityRepository: InMemoryAvailabilityRepository(),
            tutorRepository: InMemoryTutorRepository(),
            tutorNames: const {'tutor-1': 'Tutor One'},
          ),
        );
        addTearDown(() async {
          spyProvider.dispose();
          await spyRepo.closeAll();
        });

        spyProvider.watchStudentBookings('student-1');
        spyProvider.watchTutorBookings(
          'tutor-1',
          rangeStart: DateTime.utc(2026, 12, 4),
          rangeEnd: DateTime.utc(2026, 12, 5),
        );

        expect(spyRepo.hasActiveStudentListener, isTrue);
        expect(spyRepo.hasActiveTutorListener, isTrue);
        expect(spyProvider.isStudentBookingsLoading, isTrue);
        expect(spyProvider.isTutorBookingsLoading, isTrue);

        // Switching range cancels previous tutor subscription.
        spyProvider.watchTutorBookings(
          'tutor-1',
          rangeStart: DateTime.utc(2026, 12, 7),
          rangeEnd: DateTime.utc(2026, 12, 14),
        );
        await Future<void>.delayed(Duration.zero);
        expect(spyRepo.tutorCancelCount, 1);
        expect(spyRepo.hasActiveTutorListener, isTrue);

        // Stale controller errors are ignored while active controller errors surface cleanly.
        spyRepo.tutorControllers.first.addError(StateError('Stale error'));
        spyRepo.studentControllers.last.addError(
          StateError('Permission denied'),
        );
        spyRepo.tutorControllers.last.addError(
          StateError('Firestore unavailable'),
        );
        await Future<void>.delayed(Duration.zero);

        expect(spyProvider.studentBookingsError, 'Permission denied');
        expect(spyProvider.isStudentBookingsOffline, isFalse);
        expect(
          spyProvider.tutorBookingsError,
          'You are currently offline. Check your connection and try again.',
        );
        expect(spyProvider.isTutorBookingsOffline, isTrue);

        // Reset cancels both subscriptions and clears stream & error state.
        spyProvider.reset();
        await Future<void>.delayed(Duration.zero);

        expect(spyRepo.hasActiveStudentListener, isFalse);
        expect(spyRepo.hasActiveTutorListener, isFalse);
        expect(spyRepo.studentCancelCount, 1);
        expect(spyRepo.tutorCancelCount, 2);
        expect(spyProvider.studentBookingsError, isNull);
        expect(spyProvider.tutorBookingsError, isNull);
        expect(spyProvider.isStudentBookingsLoading, isFalse);
        expect(spyProvider.isTutorBookingsLoading, isFalse);
      },
    );

    test(
      'cancels active subscriptions on dispose and ignores late events',
      () async {
        final spyRepo = _SpyStreamBookingRepository();
        final nameCompleter = Completer<Map<String, String>>();
        final disposableProvider = BookingProvider(
          bookingRepository: spyRepo,
          bookingService: BookingService(
            bookingRepository: spyRepo,
            availabilityRepository: InMemoryAvailabilityRepository(),
            tutorRepository: InMemoryTutorRepository(),
            tutorNames: const {'tutor-1': 'Tutor One'},
          ),
          studentNameLookup: (_) => nameCompleter.future,
        );
        addTearDown(spyRepo.closeAll);

        disposableProvider.watchStudentBookings('student-1');
        disposableProvider.watchTutorBookings(
          'tutor-1',
          rangeStart: DateTime.utc(2026, 12, 4),
          rangeEnd: DateTime.utc(2026, 12, 5),
        );
        spyRepo.tutorControllers.last.add([
          Booking(
            id: 'b-late',
            studentId: 'student-1',
            tutorId: 'tutor-1',
            subject: 'Physics',
            startAt: DateTime.utc(2026, 12, 4, 9),
            endAt: DateTime.utc(2026, 12, 4, 10),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Tutor One',
            hourlyRateSnapshot: 500,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        ]);
        await Future<void>.delayed(Duration.zero);

        var postDisposeNotifications = 0;
        disposableProvider.addListener(() => postDisposeNotifications++);

        disposableProvider.dispose();
        nameCompleter.complete(const {'student-1': 'Late Name'});
        await Future<void>.delayed(Duration.zero);

        expect(spyRepo.hasActiveStudentListener, isFalse);
        expect(spyRepo.hasActiveTutorListener, isFalse);
        expect(postDisposeNotifications, 0);
      },
    );
  });
}
