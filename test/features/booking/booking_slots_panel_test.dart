import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/booking/domain/booking_slot.dart';
import 'package:tutortime/features/booking/presentation/widgets/booking_slots_panel.dart';

void main() {
  Widget createTestWidget({
    List<BookingSlot> slots = const [],
    String? selectedSlotId,
    ValueChanged<BookingSlot>? onSlotSelected,
    bool isLoading = false,
    String? errorMessage,
    VoidCallback? onRetry,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: BookingSlotsPanel(
          slots: slots,
          selectedSlotId: selectedSlotId,
          onSlotSelected: onSlotSelected ?? (_) {},
          isLoading: isLoading,
          errorMessage: errorMessage,
          onRetry: onRetry,
        ),
      ),
    );
  }

  final sampleSlots = [
    BookingSlot(id: 'sample-1', startsAt: DateTime(2030, 1, 15, 10)),
    BookingSlot(id: 'sample-2', startsAt: DateTime(2030, 1, 15, 14)),
  ];

  testWidgets('shows empty state when no sample slots exist', (tester) async {
    await tester.pumpWidget(createTestWidget());

    expect(find.text('No sample times'), findsOneWidget);
    expect(
      find.text(
        'There are no demonstration slots for this date. Try another date.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows loading indicator while sample slots load', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget(isLoading: true));

    expect(
      find.text('Please wait while sample times are prepared.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows error state and supports retry', (tester) async {
    var retryCalled = false;

    await tester.pumpWidget(
      createTestWidget(
        errorMessage: 'Please try again.',
        onRetry: () => retryCalled = true,
      ),
    );

    expect(find.text('Unable to load sample times'), findsOneWidget);
    expect(find.text('Please try again.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();

    expect(retryCalled, isTrue);
  });

  testWidgets('displays sample slots and reports selected slot', (
    tester,
  ) async {
    BookingSlot? selectedSlot;

    await tester.pumpWidget(
      createTestWidget(
        slots: sampleSlots,
        onSlotSelected: (slot) => selectedSlot = slot,
      ),
    );

    expect(find.text('10:00 AM'), findsOneWidget);
    expect(find.text('2:00 PM'), findsOneWidget);

    await tester.tap(find.text('10:00 AM'));
    await tester.pump();

    expect(selectedSlot, sampleSlots.first);
  });
}
