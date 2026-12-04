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
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking/domain/trusted_booking_gateway.dart';

class _SpyTrustedBookingGateway implements TrustedBookingGateway {
  _SpyTrustedBookingGateway({required this.result});

  final Booking Function() result;
  int calls = 0;
  int cancelCalls = 0;
  int rescheduleCalls = 0;
  int outcomeCalls = 0;
  String? lastStudentId;
  String? lastTutorId;
  String? lastBookingId;
  DateTime? lastStartAt;
  String? lastSubject;
  String? lastNote;
  String? lastReason;
  BookingStatus? lastOutcomeStatus;

  @override
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) async {
    calls += 1;
    lastStudentId = studentId;
    lastTutorId = tutorId;
    lastStartAt = startAt;
    lastSubject = subject;
    lastNote = note;
    return result();
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    String? reason,
  }) async {
    cancelCalls += 1;
    lastBookingId = bookingId;
    lastReason = reason;
    return result();
  }

  @override
  Future<Booking> rescheduleBooking({
    required String bookingId,
    required DateTime replacementStartAt,
    String? note,
  }) async {
    rescheduleCalls += 1;
    lastBookingId = bookingId;
    lastStartAt = replacementStartAt;
    lastNote = note;
    return result();
  }

  @override
  Future<Booking> finalizeBookingOutcome({
    required String bookingId,
    required BookingStatus status,
    String? reason,
  }) async {
    outcomeCalls += 1;
    lastBookingId = bookingId;
    lastOutcomeStatus = status;
    lastReason = reason;
    return result();
  }
}

class BookingFixture {
  DateTime now = DateTime.utc(2026, 12, 2);

  final bookingRepository = InMemoryBookingRepository();
  final tutorRepository = InMemoryTutorRepository();

  late final availabilityRepository = InMemoryAvailabilityRepository(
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

  late final service = BookingService(
    bookingRepository: bookingRepository,
    availabilityRepository: availabilityRepository,
    tutorRepository: tutorRepository,
    tutorNames: const {'tutor-1': 'Tutor One'},
    clock: () => now,
  );

  Future<void> initialize() async {
    await tutorRepository.saveTutorProfile(
      const TutorProfile(
        userId: 'tutor-1',
        subjects: ['Mathematics'],
        biography: 'Experienced tutor',
        sessionMinutes: 60,
        hourlyRate: 800,
        currency: 'BDT',
      ),
    );
  }

  DateTime get firstSlot => DateTime.utc(2026, 12, 2, 3);
  DateTime get secondSlot => DateTime.utc(2026, 12, 2, 4);

  Future<Booking> create({String studentId = 'student-1', DateTime? startAt}) {
    return service.createBooking(
      studentId: studentId,
      tutorId: 'tutor-1',
      startAt: startAt ?? firstSlot,
    );
  }

  Booking existingBooking({
    required String id,
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    BookingStatus status = BookingStatus.upcoming,
  }) {
    return Booking(
      id: id,
      studentId: studentId,
      tutorId: tutorId,
      subject: 'Mathematics',
      startAt: startAt,
      endAt: startAt.add(const Duration(hours: 1)),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Previous Tutor',
      hourlyRateSnapshot: 500,
      currencySnapshot: 'BDT',
      status: status,
    );
  }
}

void main() {
  late BookingFixture fixture;

  setUp(() async {
    fixture = BookingFixture();
    await fixture.initialize();
  });

  group('BookingService', () {
    test('creates a booking with a deterministic ID and snapshots', () async {
      final booking = await fixture.create();

      expect(booking.id, 'tutor-1_${fixture.firstSlot.microsecondsSinceEpoch}');
      expect(booking.startAt, fixture.firstSlot);
      expect(booking.endAt, fixture.firstSlot.add(const Duration(hours: 1)));
      expect(booking.sessionMinutes, 60);
      expect(booking.tutorNameSnapshot, 'Tutor One');
      expect(booking.hourlyRateSnapshot, 800);
      expect(booking.currencySnapshot, 'BDT');
    });

    test(
      'allows only one of two competing requests for the same slot',
      () async {
        final results = await Future.wait(
          [fixture.create(), fixture.create(studentId: 'student-2')].map((
            request,
          ) async {
            try {
              return await request;
            } catch (_) {
              return null;
            }
          }),
        );

        expect(results.whereType<Booking>(), hasLength(1));
        expect(
          await fixture.bookingRepository.getBookingsForTutor('tutor-1'),
          hasLength(1),
        );
      },
    );

    test('rejects a slot that starts in the past', () async {
      fixture.now = DateTime.utc(2026, 12, 2, 3, 1);

      await expectLater(fixture.create(), throwsA(isA<StateError>()));
    });

    test('rejects a slot starting less than one hour from now', () async {
      fixture.now = DateTime.utc(2026, 12, 2, 2, 1);

      await expectLater(fixture.create(), throwsA(isA<StateError>()));
    });

    test('rejects tutor time-off conflicts', () async {
      await fixture.availabilityRepository.saveTimeOff(
        TimeOff(
          id: 'off-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 12, 2, 3, 30),
          endAt: DateTime.utc(2026, 12, 2, 3, 45),
        ),
      );

      await expectLater(fixture.create(), throwsA(isA<StateError>()));
    });

    test('rejects overlapping bookings across different tutors', () async {
      await fixture.bookingRepository.saveChanges(
        bookings: [
          fixture.existingBooking(
            id: 'other-tutor-booking',
            studentId: 'student-1',
            tutorId: 'tutor-2',
            startAt: fixture.firstSlot,
          ),
        ],
        events: [],
      );

      await expectLater(fixture.create(), throwsA(isA<StateError>()));
    });

    test('rejects a fourth upcoming booking for the same student', () async {
      await fixture.bookingRepository.saveChanges(
        bookings: [
          for (var i = 0; i < 3; i++)
            fixture.existingBooking(
              id: 'existing-$i',
              studentId: 'student-1',
              tutorId: 'other-tutor-$i',
              startAt: DateTime.utc(2026, 12, 3 + i, 3),
            ),
        ],
        events: [],
      );

      await expectLater(fixture.create(), throwsA(isA<StateError>()));
    });

    test(
      'allows student cancellation exactly two hours before session',
      () async {
        fixture.now = DateTime.utc(2026, 12, 2, 1);
        final booking = await fixture.create();

        await fixture.service.cancelByStudent(
          bookingId: booking.id,
          studentId: 'student-1',
          reason: 'Schedule changed',
        );

        final cancelled = await fixture.bookingRepository.getBookingById(
          booking.id,
        );
        expect(cancelled?.status, BookingStatus.cancelled);
      },
    );

    test(
      'rejects student cancellation with less than two hours notice',
      () async {
        final booking = await fixture.create();
        fixture.now = DateTime.utc(2026, 12, 2, 1, 1);

        await expectLater(
          fixture.service.cancelByStudent(
            bookingId: booking.id,
            studentId: 'student-1',
          ),
          throwsA(isA<StateError>()),
        );

        final unchanged = await fixture.bookingRepository.getBookingById(
          booking.id,
        );
        expect(unchanged?.status, BookingStatus.upcoming);
      },
    );

    test('requires a reason for tutor cancellation', () async {
      final booking = await fixture.create();

      await expectLater(
        fixture.service.cancelByTutor(
          bookingId: booking.id,
          tutorId: 'tutor-1',
          reason: '  ',
        ),
        throwsA(isA<StateError>()),
      );

      expect(
        (await fixture.bookingRepository.getBookingById(booking.id))?.status,
        BookingStatus.upcoming,
      );
    });

    test('retains cancellation and creation lifecycle events', () async {
      final booking = await fixture.create();

      await fixture.service.cancelByStudent(
        bookingId: booking.id,
        studentId: 'student-1',
        reason: 'No longer needed',
      );

      final events = await fixture.bookingRepository.getBookingEvents(
        booking.id,
      );

      expect(events, hasLength(2));
      expect(
        events.every((event) => event.occurredAt == fixture.now.toUtc()),
        isTrue,
      );
      expect(
        events.map((event) => event.eventType),
        containsAll([
          BookingEventType.bookingCreated,
          BookingEventType.bookingCancelled,
        ]),
      );
      expect(
        events
            .lastWhere(
              (event) => event.eventType == BookingEventType.bookingCancelled,
            )
            .reason,
        'No longer needed',
      );
    });

    test('allows a cancelled slot to be booked again', () async {
      final original = await fixture.create();

      await fixture.service.cancelByStudent(
        bookingId: original.id,
        studentId: 'student-1',
      );

      final replacement = await fixture.create(studentId: 'student-2');

      expect(replacement.id, original.id);
      expect(replacement.status, BookingStatus.upcoming);

      final history = await fixture.bookingRepository.getBookingHistory(
        original.id,
      );
      expect(history, hasLength(3));
      expect(history[0].status, BookingStatus.upcoming);
      expect(history[1].status, BookingStatus.cancelled);
      expect(history.last.status, BookingStatus.upcoming);
      expect(history[1].studentId, 'student-1');
      expect(history.last.studentId, 'student-2');

      final events = await fixture.bookingRepository.getBookingEvents(
        original.id,
      );
      expect(events, hasLength(3));
    });

    test('failed rescheduling leaves the original booking unchanged', () async {
      final original = await fixture.create();

      await expectLater(
        fixture.service.reschedule(
          bookingId: original.id,
          studentId: 'student-1',
          replacementStartAt: DateTime.utc(2026, 12, 2, 6),
        ),
        throwsA(isA<StateError>()),
      );

      final unchanged = await fixture.bookingRepository.getBookingById(
        original.id,
      );
      expect(unchanged?.status, BookingStatus.upcoming);
      expect(
        await fixture.bookingRepository.getBookingsForStudent('student-1'),
        hasLength(1),
      );
    });

    test(
      'successful rescheduling retains both booking event histories',
      () async {
        final original = await fixture.create();

        final replacement = await fixture.service.reschedule(
          bookingId: original.id,
          studentId: 'student-1',
          replacementStartAt: fixture.secondSlot,
        );

        expect(replacement.status, BookingStatus.upcoming);
        expect(replacement.startAt, fixture.secondSlot);
        expect(
          (await fixture.bookingRepository.getBookingById(original.id))?.status,
          BookingStatus.cancelled,
        );

        final originalEvents = await fixture.bookingRepository.getBookingEvents(
          original.id,
        );
        final replacementEvents = await fixture.bookingRepository
            .getBookingEvents(replacement.id);

        expect(
          originalEvents.map((event) => event.eventType),
          contains(BookingEventType.bookingRescheduled),
        );
        expect(
          replacementEvents.map((event) => event.eventType),
          contains(BookingEventType.bookingCreated),
        );

        final originalHistory = await fixture.bookingRepository
            .getBookingHistory(original.id);
        final replacementHistory = await fixture.bookingRepository
            .getBookingHistory(replacement.id);
        expect(originalHistory, hasLength(2));
        expect(originalHistory.first.status, BookingStatus.upcoming);
        expect(originalHistory.last.status, BookingStatus.cancelled);
        expect(replacementHistory, hasLength(1));
        expect(replacementHistory.single.status, BookingStatus.upcoming);
        expect(
          [
            ...originalEvents,
            ...replacementEvents,
          ].every((event) => event.occurredAt == fixture.now.toUtc()),
          isTrue,
        );
      },
    );

    test('preserves booking snapshots after tutor profile changes', () async {
      final booking = await fixture.create();

      await fixture.tutorRepository.saveTutorProfile(
        const TutorProfile(
          userId: 'tutor-1',
          subjects: ['Physics'],
          biography: 'Updated profile',
          sessionMinutes: 30,
          hourlyRate: 1200,
          currency: 'USD',
        ),
      );

      final saved = await fixture.bookingRepository.getBookingById(booking.id);

      expect(saved?.subject, 'Mathematics');
      expect(saved?.sessionMinutes, 60);
      expect(saved?.tutorNameSnapshot, 'Tutor One');
      expect(saved?.hourlyRateSnapshot, 800);
      expect(saved?.currencySnapshot, 'BDT');
    });

    test('allows tutor to mark an ended session completed', () async {
      final booking = await fixture.create();
      fixture.now = DateTime.utc(2026, 12, 2, 4, 1);

      await fixture.service.markCompleted(
        bookingId: booking.id,
        tutorId: 'tutor-1',
      );

      expect(
        (await fixture.bookingRepository.getBookingById(booking.id))?.status,
        BookingStatus.completed,
      );
    });

    test(
      'allows tutor to mark an ended session no-show with a reason',
      () async {
        final booking = await fixture.create();
        fixture.now = DateTime.utc(2026, 12, 2, 4, 1);

        await fixture.service.markNoShow(
          bookingId: booking.id,
          tutorId: 'tutor-1',
          reason: 'Student did not attend',
        );

        expect(
          (await fixture.bookingRepository.getBookingById(booking.id))?.status,
          BookingStatus.noShow,
        );

        final events = await fixture.bookingRepository.getBookingEvents(
          booking.id,
        );
        expect(events.last.reason, 'Student did not attend');
      },
    );

    test('delegates booking creation to TrustedBookingGateway without direct client writes', () async {
      final remoteBooking = fixture.existingBooking(
        id: 'tutor-1_${fixture.firstSlot.microsecondsSinceEpoch}',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: fixture.firstSlot,
      );
      final gateway = _SpyTrustedBookingGateway(result: () => remoteBooking);

      final remoteService = BookingService(
        bookingRepository: fixture.bookingRepository,
        availabilityRepository: fixture.availabilityRepository,
        tutorRepository: fixture.tutorRepository,
        tutorNames: const {},
        trustedGateway: gateway,
        clock: () => fixture.now,
      );

      final created = await remoteService.createBooking(
        studentId: ' student-1 ',
        tutorId: ' tutor-1 ',
        startAt: fixture.firstSlot,
        subject: 'Mathematics',
        note: 'Practice trees',
      );

      expect(created.id, remoteBooking.id);
      expect(gateway.calls, 1);
      expect(gateway.lastStudentId, 'student-1');
      expect(gateway.lastTutorId, 'tutor-1');
      expect(gateway.lastStartAt, fixture.firstSlot.toUtc());
      expect(gateway.lastSubject, 'Mathematics');
      expect(gateway.lastNote, 'Practice trees');
      expect(
        await fixture.bookingRepository.getBookingsForStudent('student-1'),
        isEmpty,
      );
    });

    test('delegates booking creation to TrustedBookingGateway without direct client writes', () async {
      final remoteBooking = fixture.existingBooking(
        id: 'tutor-1_${fixture.firstSlot.microsecondsSinceEpoch}',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: fixture.firstSlot,
      );
      final gateway = _SpyTrustedBookingGateway(result: () => remoteBooking);

      final remoteService = BookingService(
        bookingRepository: fixture.bookingRepository,
        availabilityRepository: fixture.availabilityRepository,
        tutorRepository: fixture.tutorRepository,
        tutorNames: const {},
        trustedGateway: gateway,
        clock: () => fixture.now,
      );

      final created = await remoteService.createBooking(
        studentId: ' student-1 ',
        tutorId: ' tutor-1 ',
        startAt: fixture.firstSlot,
        subject: 'Mathematics',
        note: 'Practice trees',
      );

      expect(created.id, remoteBooking.id);
      expect(gateway.calls, 1);
      expect(gateway.lastStudentId, 'student-1');
      expect(gateway.lastTutorId, 'tutor-1');
      expect(gateway.lastStartAt, fixture.firstSlot.toUtc());
      expect(gateway.lastSubject, 'Mathematics');
      expect(gateway.lastNote, 'Practice trees');
      expect(
        await fixture.bookingRepository.getBookingsForStudent('student-1'),
        isEmpty,
      );

      await remoteService.cancelByStudent(
        bookingId: remoteBooking.id,
        studentId: 'student-1',
        reason: 'Family emergency',
      );
      expect(gateway.cancelCalls, 1);
      expect(gateway.lastBookingId, remoteBooking.id);
      expect(gateway.lastReason, 'Family emergency');

      await remoteService.reschedule(
        bookingId: remoteBooking.id,
        studentId: 'student-1',
        replacementStartAt: fixture.secondSlot,
      );
      expect(gateway.rescheduleCalls, 1);
      expect(gateway.lastBookingId, remoteBooking.id);
      expect(gateway.lastStartAt, fixture.secondSlot.toUtc());

      await remoteService.markCompleted(
        bookingId: remoteBooking.id,
        tutorId: 'tutor-1',
      );
      expect(gateway.outcomeCalls, 1);
      expect(gateway.lastOutcomeStatus, BookingStatus.completed);

      await remoteService.markNoShow(
        bookingId: remoteBooking.id,
        tutorId: 'tutor-1',
        reason: 'Student absent',
      );
      expect(gateway.outcomeCalls, 2);
      expect(gateway.lastOutcomeStatus, BookingStatus.noShow);
      expect(gateway.lastReason, 'Student absent');
    });

    test('resolves tutor name dynamically via tutorNameLookup when tutorNames is empty', () async {
      final dynamicService = BookingService(
        bookingRepository: fixture.bookingRepository,
        availabilityRepository: fixture.availabilityRepository,
        tutorRepository: fixture.tutorRepository,
        tutorNames: const {},
        tutorNameLookup: (tutorId) async =>
            tutorId == 'tutor-1' ? 'Dr. Dynamic Tutor' : null,
        clock: () => fixture.now,
      );

      final created = await dynamicService.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: fixture.firstSlot,
      );

      expect(created.tutorNameSnapshot, 'Dr. Dynamic Tutor');
    });

    test('preserves selected subject on createBooking and student note on reschedule', () async {
      final created = await fixture.service.createBooking(
        studentId: 'student-1',
        tutorId: 'tutor-1',
        startAt: fixture.firstSlot,
        subject: 'Calculus',
        note: 'Need help with integration by parts',
      );
      expect(created.subject, 'Calculus');
      expect(created.note, 'Need help with integration by parts');

      final rescheduled = await fixture.service.reschedule(
        bookingId: created.id,
        studentId: 'student-1',
        replacementStartAt: fixture.secondSlot,
      );
      expect(rescheduled.note, 'Need help with integration by parts');
    });
  });
}
