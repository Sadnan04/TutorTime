import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/booking_repository.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking_management/presentation/screens/booking_details_screen.dart';
import 'package:tutortime/features/booking_management/presentation/screens/tutor_schedule_screen.dart';

class _ErrorOnceTutorRepo implements BookingRepository {
  _ErrorOnceTutorRepo(this._inner);

  final InMemoryBookingRepository _inner;
  bool failNext = true;

  @override
  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  }) {
    if (failNext) {
      failNext = false;
      return Stream<List<Booking>>.error(
        StateError('You appear to be offline.'),
      );
    }
    return _inner.watchBookingsForTutor(
      tutorId,
      rangeStartUtc: rangeStartUtc,
      rangeEndUtc: rangeEndUtc,
      limit: limit,
    );
  }

  @override
  Future<Booking?> getBookingById(String bookingId) =>
      _inner.getBookingById(bookingId);

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) =>
      _inner.getBookingEvents(bookingId);

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) =>
      _inner.getBookingHistory(bookingId);

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) =>
      _inner.getBookingsForStudent(studentId);

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) =>
      _inner.getBookingsForTutor(tutorId);

  @override
  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  }) => _inner.saveChanges(bookings: bookings, events: events);

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) => _inner.watchBookingsForStudent(studentId, limit: limit);
}

void main() {
  late InMemoryBookingRepository repository;
  late Booking testBooking;

  setUp(() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 12);

    testBooking = Booking(
      id: 'test-booking',
      studentId: 'student-001',
      tutorId: 'tutor-001',
      subject: 'Flutter',
      startAt: start,
      endAt: start.add(const Duration(hours: 1)),
      sessionMinutes: 60,
      tutorNameSnapshot: 'Test Tutor',
      hourlyRateSnapshot: 800,
      currencySnapshot: 'BDT',
      status: BookingStatus.upcoming,
    );

    repository = InMemoryBookingRepository(
      initialBookings: [testBooking],
      initialEvents: [],
    );
  });

  Widget createTestWidget({DateTime Function()? clock}) {
    final effectiveClock =
        clock ?? () => testBooking.endAt.add(const Duration(minutes: 10));
    final provider = BookingProvider(
      bookingRepository: repository,
      clock: effectiveClock,
      bookingService: BookingService(
        bookingRepository: repository,
        availabilityRepository: InMemoryAvailabilityRepository(),
        tutorRepository: InMemoryTutorRepository(),
        tutorNames: const {'tutor-001': 'Test Tutor'},
        clock: effectiveClock,
      ),
      initialStudentNames: const {'student-001': 'Student One'},
    );
    addTearDown(provider.dispose);
    return BookingScope(
      notifier: provider,
      child: MaterialApp(
        home: TutorScheduleScreen(tutorId: 'tutor-001', clock: effectiveClock),
      ),
    );
  }

  testWidgets('shows tutor schedule and session information', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Tutor Schedule'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.textContaining('Student:'), findsOneWidget);
    expect(find.textContaining('60 minutes'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('No-show'), findsOneWidget);
    expect(find.text('Cancel session'), findsOneWidget);
  });

  testWidgets('switches between day and week views', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsOneWidget);

    final expectedSessionDate = MaterialLocalizations.of(
      tester.element(find.byType(TutorScheduleScreen)),
    ).formatMediumDate(testBooking.startAt.toLocal());

    expect(find.text(expectedSessionDate), findsOneWidget);

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsOneWidget);
  });

  testWidgets('disables Completed and No-show before session ends', (
    tester,
  ) async {
    final beforeEnd = testBooking.startAt.subtract(const Duration(hours: 1));
    await tester.pumpWidget(createTestWidget(clock: () => beforeEnd));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Completed and No-show become available after the session ends.',
      ),
      findsOneWidget,
    );
    final completedButton = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Completed'),
        matching: find.byType(OutlinedButton),
      ),
    );
    final noShowButton = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('No-show'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(completedButton.onPressed, isNull);
    expect(noShowButton.onPressed, isNull);
  });

  testWidgets(
    'confirms completed session action and persists status and event',
    (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();

      expect(find.text('Mark as Completed?'), findsOneWidget);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Session marked as Completed.'), findsOneWidget);
      final saved = await repository.getBookingById(testBooking.id);
      expect(saved?.status, BookingStatus.completed);
      final events = await repository.getBookingEvents(testBooking.id);
      expect(
        events.any((e) => e.eventType == BookingEventType.bookingCompleted),
        isTrue,
      );
    },
  );

  testWidgets('confirms no-show session action and persists status and event', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('No-show'));
    await tester.pumpAndSettle();

    expect(find.text('Mark as No-show?'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Session marked as No-show.'), findsOneWidget);
    final saved = await repository.getBookingById(testBooking.id);
    expect(saved?.status, BookingStatus.noShow);
    final events = await repository.getBookingEvents(testBooking.id);
    expect(
      events.any(
        (e) =>
            e.eventType == BookingEventType.bookingNoShow &&
            e.reason == 'Student did not attend',
      ),
      isTrue,
    );
  });
  testWidgets(
    'requires a cancellation reason, persists tutor cancellation, and shows reason to student',
    (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel session'));
      await tester.pumpAndSettle();

      expect(find.text('Required cancellation reason'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel session'), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'Schedule conflict');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm cancellation'), findsOneWidget);
      expect(find.textContaining('Schedule conflict'), findsOneWidget);

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('Session cancelled.'), findsOneWidget);
      final saved = await repository.getBookingById(testBooking.id);
      expect(saved?.status, BookingStatus.cancelled);
      final events = await repository.getBookingEvents(testBooking.id);
      expect(
        events.any(
          (e) =>
              e.eventType == BookingEventType.bookingCancelled &&
              e.reason == 'Schedule conflict',
        ),
        isTrue,
      );

      // Verify student BookingDetailsScreen renders the retained tutor reason.
      await tester.pumpWidget(
        MaterialApp(
          home: BookingDetailsScreen(booking: saved!, repository: repository),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Tutor cancellation note: Schedule conflict'),
        findsOneWidget,
      );
      expect(find.textContaining('Reason: Schedule conflict'), findsOneWidget);
    },
  );

  testWidgets(
    'displays student notes, Unknown user for missing students, range navigation, and live updates',
    (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final tomorrow = today.add(const Duration(days: 1));
      final repo = InMemoryBookingRepository(
        initialBookings: [
          Booking(
            id: 'today-1',
            studentId: 'student-1',
            tutorId: 'tutor-001',
            subject: 'Data Structures',
            startAt: DateTime(today.year, today.month, today.day, 10),
            endAt: DateTime(today.year, today.month, today.day, 11),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Tutor One',
            hourlyRateSnapshot: 800,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
            note: 'Review chapter 4 graphs',
          ),
          Booking(
            id: 'other-tutor',
            studentId: 'student-1',
            tutorId: 'tutor-999',
            subject: 'Hidden Subject',
            startAt: DateTime(today.year, today.month, today.day, 10),
            endAt: DateTime(today.year, today.month, today.day, 11),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Other Tutor',
            hourlyRateSnapshot: 800,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
          Booking(
            id: 'tomorrow-1',
            studentId: 'missing-student',
            tutorId: 'tutor-001',
            subject: 'Compilers',
            startAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14),
            endAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 15),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Tutor One',
            hourlyRateSnapshot: 800,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        ],
      );

      final provider = BookingProvider(
        bookingRepository: repo,
        bookingService: BookingService(
          bookingRepository: repo,
          availabilityRepository: InMemoryAvailabilityRepository(),
          tutorRepository: InMemoryTutorRepository(),
          tutorNames: const {'tutor-001': 'Tutor One'},
        ),
        studentNameLookup: (ids) async => {
          for (final id in ids)
            id: id == 'student-1' ? 'Amina Student' : 'Unknown user',
        },
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        BookingScope(
          notifier: provider,
          child: const MaterialApp(
            home: TutorScheduleScreen(tutorId: 'tutor-001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data Structures'), findsOneWidget);
      expect(find.text('Student: Amina Student'), findsOneWidget);
      expect(
        find.text('Student note: Review chapter 4 graphs'),
        findsOneWidget,
      );
      expect(find.text('Hidden Subject'), findsNothing);
      expect(find.text('Compilers'), findsNothing);

      // Navigate to next day -> sees Compilers with Unknown user fallback.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();

      expect(find.text('Data Structures'), findsNothing);
      expect(find.text('Compilers'), findsOneWidget);
      expect(find.text('Student: Unknown user'), findsOneWidget);
      expect(find.text('No student note provided.'), findsOneWidget);

      // Live update pushes a new session onto tomorrow cleanly.
      await repo.saveChanges(
        bookings: [
          Booking(
            id: 'tomorrow-live',
            studentId: 'student-1',
            tutorId: 'tutor-001',
            subject: 'Operating Systems',
            startAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 16),
            endAt: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 17),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Tutor One',
            hourlyRateSnapshot: 800,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
            note: 'Deadlocks question',
          ),
        ],
        events: const [],
      );
      await tester.pumpAndSettle();
      expect(find.text('Operating Systems'), findsOneWidget);
      expect(find.text('Student note: Deadlocks question'), findsOneWidget);

      // Jump far ahead to verify empty state.
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(
        find.text('No sessions scheduled for this period.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders offline error state and recovers on retry', (
    tester,
  ) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final inner = InMemoryBookingRepository(
      initialBookings: [
        Booking(
          id: 'b-retry',
          studentId: 'student-1',
          tutorId: 'tutor-001',
          subject: 'Recovered Session',
          startAt: DateTime(today.year, today.month, today.day, 11),
          endAt: DateTime(today.year, today.month, today.day, 12),
          sessionMinutes: 60,
          tutorNameSnapshot: 'Tutor One',
          hourlyRateSnapshot: 800,
          currencySnapshot: 'BDT',
          status: BookingStatus.upcoming,
        ),
      ],
    );
    final failingRepo = _ErrorOnceTutorRepo(inner);

    await tester.pumpWidget(
      MaterialApp(
        home: TutorScheduleScreen(
          repository: failingRepo,
          tutorId: 'tutor-001',
          studentNames: const {'student-1': 'Amina Student'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Recovered Session'), findsOneWidget);
    expect(find.text('Student: Amina Student'), findsOneWidget);
  });

  testWidgets(
    'updates TutorScheduleScreen UI automatically when live stream emits changes',
    (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      DateTime effectiveClock() =>
          DateTime(today.year, today.month, today.day, 8);
      final liveRepo = InMemoryBookingRepository();
      final provider = BookingProvider(
        bookingRepository: liveRepo,
        clock: effectiveClock,
        bookingService: BookingService(
          bookingRepository: liveRepo,
          availabilityRepository: InMemoryAvailabilityRepository(),
          tutorRepository: InMemoryTutorRepository(),
          tutorNames: const {'tutor-001': 'Test Tutor'},
          clock: effectiveClock,
        ),
        initialStudentNames: const {'student-1': 'Amina Student'},
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        BookingScope(
          notifier: provider,
          child: MaterialApp(
            home: TutorScheduleScreen(
              tutorId: 'tutor-001',
              initialDate: today,
              clock: effectiveClock,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No sessions scheduled for this period.'),
        findsOneWidget,
      );

      await liveRepo.saveChanges(
        bookings: [
          Booking(
            id: 'live-tutor-booking',
            studentId: 'student-1',
            tutorId: 'tutor-001',
            subject: 'Live Distributed Systems',
            startAt: DateTime(today.year, today.month, today.day, 14),
            endAt: DateTime(today.year, today.month, today.day, 15),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Test Tutor',
            hourlyRateSnapshot: 800,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        ],
        events: const [],
      );
      await tester.pumpAndSettle();

      expect(find.text('Live Distributed Systems'), findsOneWidget);
      expect(find.text('Student: Amina Student'), findsOneWidget);
    },
  );
}
