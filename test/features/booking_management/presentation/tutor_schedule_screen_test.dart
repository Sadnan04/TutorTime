import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/features/booking_management/presentation/screens/tutor_schedule_screen.dart';

void main() {
  late InMemoryBookingRepository repository;
  late Booking testBooking;

  setUp(() {
    final start = DateTime.now().add(const Duration(hours: 2));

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

  Widget createTestWidget() {
    return MaterialApp(
      home: TutorScheduleScreen(
        repository: repository,
        tutorId: 'tutor-001',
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

    final expectedSessionDate =
        MaterialLocalizations.of(
          tester.element(find.byType(TutorScheduleScreen)),
        ).formatMediumDate(testBooking.startAt.toLocal());

    expect(find.text(expectedSessionDate), findsOneWidget);

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();

    expect(find.text('Flutter'), findsOneWidget);
  });

  testWidgets('confirms completed session action', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(find.text('Mark as Completed?'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(
      find.text('Prototype only: Completed was not saved.'),
      findsOneWidget,
    );
  });

  testWidgets('confirms no-show session action', (tester) async {
    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('No-show'));
    await tester.pumpAndSettle();

    expect(find.text('Mark as No-show?'), findsOneWidget);

    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(
      find.text('Prototype only: No-show was not saved.'),
      findsOneWidget,
    );
  });
  testWidgets('requires a cancellation reason and confirms cancellation', (
    tester,
  ) async {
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

    expect(
      find.text('Prototype only: cancellation was not saved.'),
      findsOneWidget,
    );
  });
}




