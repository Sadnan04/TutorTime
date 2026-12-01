import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/booking/presentation/screens/booking_screen.dart';
import 'package:tutortime/features/tutor_discovery/domain/tutor.dart';

void main() {
  const tutor = Tutor(
    id: 'test-tutor',
    name: 'Test Tutor',
    subjects: ['Mathematics', 'Physics'],
    biography: 'A test tutor biography.',
    sessionMinutes: 60,
    hourlyNote: 'Contact to discuss arrangements.',
  );

  Widget createTestWidget() {
    return const MaterialApp(home: BookingScreen(tutor: tutor));
  }

  testWidgets('displays tutor information and 14 date choices', (tester) async {
    await tester.pumpWidget(createTestWidget());

    expect(find.text('Select a session'), findsOneWidget);
    expect(find.text('Test Tutor'), findsOneWidget);
    expect(find.text('Choose a date'), findsOneWidget);
    expect(find.text('Session information'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Not specified'), findsOneWidget);
    expect(find.text('Session note'), findsOneWidget);
    final dateList = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(ChoiceChip),
    );
    var visibleDateCount = dateList.evaluate().length;
    await tester.drag(find.byType(ListView).first, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    visibleDateCount += dateList.evaluate().length;
    expect(visibleDateCount, greaterThanOrEqualTo(14));
    expect(
      find.text('Sample availability only. No session is reserved or saved.'),
      findsOneWidget,
    );
  });

  testWidgets('selects a future slot, adds a note and confirms prototype', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    final today = DateUtils.dateOnly(DateTime.now());
    var selectedDate = today.add(const Duration(days: 1));

    if (selectedDate.weekday == DateTime.sunday) {
      selectedDate = selectedDate.add(const Duration(days: 1));
    }

    final dateChip = find
        .ancestor(
          of: find.text('${selectedDate.day}').first,
          matching: find.byType(ChoiceChip),
        )
        .first;

    await tester.ensureVisible(dateChip);
    await tester.tap(dateChip);
    await tester.pumpAndSettle();

    expect(find.text('10:00 AM'), findsOneWidget);

    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();

    final noteField = find.byType(TextField);
    await tester.ensureVisible(noteField);
    await tester.enterText(noteField, 'Please help me with algebra.');

    await tester.ensureVisible(find.text('Review session'));
    await tester.tap(find.text('Review session'));
    await tester.pumpAndSettle();

    expect(find.text('Review session'), findsOneWidget);
    expect(find.text('Check your session details'), findsOneWidget);
    expect(find.text('Test Tutor'), findsOneWidget);
    expect(find.text('Please help me with algebra.'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Not specified'), findsOneWidget);

    await tester.tap(find.text('Confirm prototype selection'));
    await tester.pumpAndSettle();

    expect(find.text('Prototype confirmation complete'), findsOneWidget);
    expect(
      find.text(
        'This was only a demonstration. No booking was created, reserved, or saved.',
      ),
      findsOneWidget,
    );
    expect(find.text('Back to session selection'), findsOneWidget);
  });
}
