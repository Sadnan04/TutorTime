import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_booking_repository.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/features/booking_management/presentation/screens/booking_details_screen.dart';
import 'package:tutortime/features/booking_management/presentation/screens/my_bookings_screen.dart';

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
      home: MyBookingsScreen(
        repository: repository,
        studentId: 'student-001',
      ),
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

    await tester.enterText(
      find.byType(TextField),
      'Schedule conflict',
    );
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
  testWidgets('selects a new date and confirms rescheduling', (
    tester,
  ) async {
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
}









