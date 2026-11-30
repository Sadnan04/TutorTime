import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/availability/domain/availability_interval.dart';
import 'package:tutortime/features/availability/presentation/widgets/weekly_availability_section.dart';

void main() {
  Widget createTestWidget({
    Map<String, List<AvailabilityInterval>> availability = const {},
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: WeeklyAvailabilitySection(
            initialAvailability: availability,
            onChanged: (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('displays all seven days of the week', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    for (final day in [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ]) {
      expect(find.text(day), findsOneWidget);
    }
  });

  testWidgets('shows an empty message for days without availability', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    expect(find.text('No teaching hours added.'), findsNWidgets(7));
  });

  testWidgets('displays existing teaching intervals', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        availability: {
          'Monday': [
            const AvailabilityInterval(
              startMinutes: 9 * 60,
              endMinutes: 12 * 60,
            ),
          ],
        },
      ),
    );

    expect(find.textContaining('9:00'), findsOneWidget);
    expect(find.textContaining('12:00'), findsOneWidget);
    expect(find.text('No teaching hours added.'), findsNWidgets(6));
  });
}
