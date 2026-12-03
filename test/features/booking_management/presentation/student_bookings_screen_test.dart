import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/repositories/booking_repository.dart';
import 'package:tutortime/core/providers/booking_provider.dart';
import 'package:tutortime/core/providers/booking_scope.dart';
import 'package:tutortime/features/booking/domain/booking_service.dart';
import 'package:tutortime/features/booking_management/presentation/screens/booking_details_screen.dart';
import 'package:tutortime/features/booking_management/presentation/screens/my_bookings_screen.dart';

class _ErrorOnceBookingRepository implements BookingRepository {
  _ErrorOnceBookingRepository(this._inner);

  final InMemoryBookingRepository _inner;
  bool failNextWatch = true;

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) {
    if (failNextWatch) {
      failNextWatch = false;
      return Stream<List<Booking>>.error(
        StateError('You appear to be offline.'),
      );
    }
    return _inner.watchBookingsForStudent(studentId, limit: limit);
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
}

void main() {
  late InMemoryBookingRepository repository;

  setUp(() {
    repository = InMemoryBookingRepository(
      initialBookings: SeedData.bookings,
      initialEvents: SeedData.bookingEvents,
    );
  });

  Widget createTestWidget() {
    return MaterialApp(
      home: MyBookingsScreen(repository: repository, studentId: 'student-001'),
    );
  }

  testWidgets('shows upcoming bookings and past bookings tabs', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('My Bookings'), findsOneWidget);
    expect(find.text('Upcoming'), findsNWidgets(2));
    expect(find.text('Past'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();

    expect(find.text('Physics'), findsOneWidget);
  });

  testWidgets('opens booking details when a booking card is tapped', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter'));
    await tester.pumpAndSettle();

    expect(find.byType(BookingDetailsScreen), findsOneWidget);
    expect(find.text('Booking Details'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
    expect(find.text('Booking History'), findsOneWidget);
    expect(find.text('Reschedule session'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Request cancellation'), findsOneWidget);
  });

  testWidgets('requires a cancellation reason and confirms cancellation', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Request cancellation'));
    await tester.pumpAndSettle();

    expect(find.text('Cancellation reason'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Request cancellation'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField), 'Schedule conflict');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm cancellation'), findsOneWidget);
    expect(find.textContaining('Schedule conflict'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(
      find.text('Prototype only: cancellation was not saved.'),
      findsOneWidget,
    );
  });
  testWidgets('selects a new date and confirms rescheduling', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Flutter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reschedule session'));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);

    await tester.tap(find.text('5').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(TimePickerDialog), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm rescheduling'), findsOneWidget);
    expect(find.textContaining('Proposed date:'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(
      find.text('Prototype only: rescheduling was not saved.'),
      findsOneWidget,
    );
  });
  testWidgets('past booking details do not show management actions', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Past'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Physics'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Reason: Schedule changed'), findsOneWidget);
    expect(find.byType(BookingDetailsScreen), findsOneWidget);
    expect(find.text('Booking Details'), findsOneWidget);
    expect(find.text('Reschedule session'), findsNothing);
    expect(find.text('Request cancellation'), findsNothing);
  });

  testWidgets(
    'isolates student bookings, moves ended upcoming bookings to Past, and shows Unknown user fallback',
    (tester) async {
      final nowUtc = DateTime.utc(2026, 12, 4, 12);
      final customRepo = InMemoryBookingRepository(
        initialBookings: [
          Booking(
            id: 'future-upcoming',
            studentId: 'student-1',
            tutorId: 'tutor-1',
            subject: 'Algorithms',
            startAt: nowUtc.add(const Duration(hours: 4)),
            endAt: nowUtc.add(const Duration(hours: 5)),
            sessionMinutes: 60,
            tutorNameSnapshot: '',
            hourlyRateSnapshot: 500,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
          Booking(
            id: 'ended-upcoming',
            studentId: 'student-1',
            tutorId: 'tutor-2',
            subject: 'Databases',
            startAt: nowUtc.subtract(const Duration(hours: 2)),
            endAt: nowUtc.subtract(const Duration(hours: 1)),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Dr. Karin',
            hourlyRateSnapshot: 600,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
          Booking(
            id: 'other-student',
            studentId: 'student-2',
            tutorId: 'tutor-1',
            subject: 'Compilers',
            startAt: nowUtc.add(const Duration(hours: 6)),
            endAt: nowUtc.add(const Duration(hours: 7)),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Other Tutor',
            hourlyRateSnapshot: 700,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        ],
      );

      final provider = BookingProvider(
        bookingRepository: customRepo,
        clock: () => nowUtc,
        bookingService: BookingService(
          bookingRepository: customRepo,
          availabilityRepository: InMemoryAvailabilityRepository(),
          tutorRepository: InMemoryTutorRepository(),
          tutorNames: const {},
          clock: () => nowUtc,
        ),
      );
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        BookingScope(
          notifier: provider,
          child: MaterialApp(
            home: MyBookingsScreen(studentId: 'student-1', clock: () => nowUtc),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Own future upcoming session appears; ended session moved to Past; other student hidden.
      expect(find.text('Algorithms'), findsOneWidget);
      expect(find.text('Tutor: Unknown user'), findsOneWidget);
      expect(find.text('Databases'), findsNothing);
      expect(find.text('Compilers'), findsNothing);

      // Live stream update emits a new booking cleanly.
      await customRepo.saveChanges(
        bookings: [
          Booking(
            id: 'live-added',
            studentId: 'student-1',
            tutorId: 'tutor-3',
            subject: 'Operating Systems',
            startAt: nowUtc.add(const Duration(hours: 8)),
            endAt: nowUtc.add(const Duration(hours: 9)),
            sessionMinutes: 60,
            tutorNameSnapshot: 'Prof. Malik',
            hourlyRateSnapshot: 900,
            currencySnapshot: 'BDT',
            status: BookingStatus.upcoming,
          ),
        ],
        events: const [],
      );
      await tester.pumpAndSettle();
      expect(find.text('Operating Systems'), findsOneWidget);

      // Ended session appears under Past tab.
      await tester.tap(find.text('Past'));
      await tester.pumpAndSettle();
      expect(find.text('Databases'), findsOneWidget);
      expect(find.text('Compilers'), findsNothing);
    },
  );

  testWidgets('displays offline retry state and Load more pagination control', (
    tester,
  ) async {
    final nowUtc = DateTime.utc(2026, 12, 4, 12);
    final manyBookings = List<Booking>.generate(
      35,
      (i) => Booking(
        id: 'b-$i',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Subject $i',
        startAt: nowUtc.add(Duration(days: i + 1)),
        endAt: nowUtc.add(Duration(days: i + 1, hours: 1)),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Tutor One',
        hourlyRateSnapshot: 500,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      ),
    );
    final inner = InMemoryBookingRepository(initialBookings: manyBookings);
    final failingRepo = _ErrorOnceBookingRepository(inner);

    await tester.pumpWidget(
      MaterialApp(
        home: MyBookingsScreen(
          repository: failingRepo,
          studentId: 'student-1',
          clock: () => nowUtc,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Subject 5'), findsOneWidget);
    expect(find.text('Subject 0'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -10000));
    await tester.pumpAndSettle();
    expect(find.text('Load more'), findsOneWidget);

    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(find.text('Load more'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, 10000));
    await tester.pumpAndSettle();
    expect(find.text('Subject 0'), findsOneWidget);
  });
}
