import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/availability/domain/availability_interval.dart';
import 'package:tutortime/features/availability/presentation/widgets/weekly_availability_section.dart';

void main() {
  Widget createTestWidget({
    Map<String, List<AvailabilityInterval>> availability = const {},
    ValueChanged<Map<String, List<AvailabilityInterval>>>? onChanged,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: WeeklyAvailabilitySection(
            initialAvailability: availability,
            onChanged: onChanged ?? (_) {},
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

  testWidgets('displays edit and remove controls for an interval', (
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

    expect(find.byTooltip('Edit interval'), findsOneWidget);
    expect(find.byTooltip('Remove interval'), findsOneWidget);
  });

  testWidgets('removes an interval and notifies the parent', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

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
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.byTooltip('Remove interval'));
    await tester.pump();

    expect(updatedAvailability, isNotNull);
    expect(updatedAvailability!['Monday'], isEmpty);
    expect(find.text('No teaching hours added.'), findsNWidgets(7));
    expect(find.text('Availability interval removed.'), findsOneWidget);
  });

  testWidgets('adds a valid interval and notifies the parent', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    Future<void> selectTime(int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), hour.toString());
      await tester.enterText(fields.at(1), minute.toString());
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      createTestWidget(
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();

    await selectTime(10, 0);
    await selectTime(11, 0);

    expect(updatedAvailability, isNotNull);
    expect(updatedAvailability!['Monday'], hasLength(1));
    expect(updatedAvailability!['Monday']!.single.startMinutes, 600);
    expect(updatedAvailability!['Monday']!.single.endMinutes, 660);
  });
  testWidgets('rejects an interval when end time is before start time', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    Future<void> selectTime(int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), hour.toString());
      await tester.enterText(fields.at(1), minute.toString());
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      createTestWidget(
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();

    await selectTime(11, 0);
    await selectTime(10, 0);

    expect(updatedAvailability, isNull);
    expect(find.text('No teaching hours added.'), findsNWidgets(7));
    expect(
      find.text('End time must be later than start time.'),
      findsOneWidget,
    );
  });

  testWidgets('rejects an interval that overlaps an existing interval', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    Future<void> selectTime(int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), hour.toString());
      await tester.enterText(fields.at(1), minute.toString());
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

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
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();

    await selectTime(10, 0);
    await selectTime(11, 0);

    expect(updatedAvailability, isNull);
    expect(
      find.text('This interval overlaps another interval on Monday.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Remove interval'), findsOneWidget);
  });

  testWidgets('does not add an interval when start time is cancelled', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    await tester.pumpWidget(
      createTestWidget(
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(updatedAvailability, isNull);
    expect(find.text('No teaching hours added.'), findsNWidgets(7));
  });

  testWidgets('does not add an interval when end time is cancelled', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    await tester.pumpWidget(
      createTestWidget(
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '10');
    await tester.enterText(fields.at(1), '0');
    await tester.pumpAndSettle();

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(updatedAvailability, isNull);
    expect(find.text('No teaching hours added.'), findsNWidgets(7));
  });

  testWidgets('edits an existing interval and notifies the parent', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    Future<void> selectTime(int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), hour.toString());
      await tester.enterText(fields.at(1), minute.toString());
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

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
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.byTooltip('Edit interval'));
    await tester.pumpAndSettle();

    await selectTime(10, 0);
    await selectTime(1, 0);

    expect(updatedAvailability, isNotNull);
    expect(updatedAvailability!['Monday'], hasLength(1));
    expect(updatedAvailability!['Monday']!.single.startMinutes, 600);
    expect(updatedAvailability!['Monday']!.single.endMinutes, 780);
  });

  testWidgets('sorts newly added intervals by start time', (
    WidgetTester tester,
  ) async {
    Map<String, List<AvailabilityInterval>>? updatedAvailability;

    Future<void> selectTime(int hour, int minute) async {
      await tester.tap(find.byIcon(Icons.keyboard_outlined).first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), hour.toString());
      await tester.enterText(fields.at(1), minute.toString());
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      createTestWidget(
        onChanged: (availability) {
          updatedAvailability = availability;
        },
      ),
    );

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();
    await selectTime(10, 0);
    await selectTime(11, 0);

    await tester.tap(find.text('Add time').first);
    await tester.pumpAndSettle();
    await selectTime(8, 0);
    await selectTime(9, 0);

    final mondayIntervals = updatedAvailability!['Monday']!;

    expect(mondayIntervals, hasLength(2));
    expect(mondayIntervals[0].startMinutes, 480);
    expect(mondayIntervals[1].startMinutes, 600);
  });
}
