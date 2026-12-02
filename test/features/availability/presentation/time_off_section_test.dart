import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/availability/presentation/widgets/time_off_section.dart';

void main() {
  Widget createTestWidget({
    List<TimeOffEntry> entries = const [],
    ValueChanged<List<TimeOffEntry>>? onChanged,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: TimeOffSection(
            initialEntries: entries,
            onChanged: onChanged ?? (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('shows empty message when no time off is planned', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    expect(find.text('No planned time off.'), findsOneWidget);
    expect(find.text('Add time off'), findsOneWidget);
  });

  testWidgets('displays an existing time-off date range and reason', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        entries: [
          TimeOffEntry(
            startDate: DateTime(2027, 1, 10),
            endDate: DateTime(2027, 1, 12),
            reason: 'Personal leave',
          ),
        ],
      ),
    );

    expect(find.text('10/01/2027 \u2013 12/01/2027'), findsOneWidget);
    expect(find.text('Personal leave'), findsOneWidget);
  });

  testWidgets('displays edit and remove controls for an entry', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      createTestWidget(
        entries: [
          TimeOffEntry(
            startDate: DateTime(2027, 2, 5),
            endDate: DateTime(2027, 2, 5),
          ),
        ],
      ),
    );

    expect(find.byTooltip('Edit time off'), findsOneWidget);
    expect(find.byTooltip('Remove time off'), findsOneWidget);
    expect(find.text('05/02/2027'), findsOneWidget);
  });

  testWidgets('removes a time-off entry and notifies the parent', (
    WidgetTester tester,
  ) async {
    List<TimeOffEntry>? updatedEntries;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TimeOffSection(
            initialEntries: [
              TimeOffEntry(
                startDate: DateTime(2027, 3, 5),
                endDate: DateTime(2027, 3, 5),
                reason: 'Appointment',
              ),
            ],
            onChanged: (entries) {
              updatedEntries = entries;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Remove time off'));
    await tester.pump();

    expect(updatedEntries, isEmpty);
    expect(find.text('No planned time off.'), findsOneWidget);
  });
  testWidgets('does not add an entry when the start date picker is cancelled', (
    WidgetTester tester,
  ) async {
    List<TimeOffEntry>? updatedEntries;

    await tester.pumpWidget(
      createTestWidget(onChanged: (entries) => updatedEntries = entries),
    );

    await tester.tap(find.text('Add time off'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(updatedEntries, isNull);
    expect(find.text('No planned time off.'), findsOneWidget);
  });

  testWidgets('adds a time-off entry and notifies the parent', (
    WidgetTester tester,
  ) async {
    List<TimeOffEntry>? updatedEntries;

    await tester.pumpWidget(
      createTestWidget(onChanged: (entries) => updatedEntries = entries),
    );

    await tester.tap(find.text('Add time off'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Personal leave');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(updatedEntries, hasLength(1));
    expect(updatedEntries!.first.reason, 'Personal leave');
    expect(updatedEntries!.first.id, isNotNull);
    expect(updatedEntries!.first.startDate, updatedEntries!.first.endDate);
  });
}
