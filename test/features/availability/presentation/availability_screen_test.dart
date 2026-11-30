import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/availability/presentation/screens/availability_screen.dart';

void main() {
  Future<void> openAvailabilityScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AvailabilityScreen())),
    );
  }

  testWidgets('displays weekly availability and planned time off sections', (
    WidgetTester tester,
  ) async {
    await openAvailabilityScreen(tester);

    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('Planned time off'), findsOneWidget);
    expect(
      find.text('Set your regular teaching hours and planned days off.'),
      findsOneWidget,
    );
  });

  testWidgets('displays sample availability and planned time off', (
    WidgetTester tester,
  ) async {
    await openAvailabilityScreen(tester);

    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Tuesday'), findsOneWidget);
    expect(find.text('Personal leave'), findsOneWidget);
  });

  testWidgets('save displays session-only confirmation', (
    WidgetTester tester,
  ) async {
    await openAvailabilityScreen(tester);

    await tester.ensureVisible(find.text('Save availability'));
    await tester.tap(find.text('Save availability'));
    await tester.pump();

    expect(
      find.text(
        'Availability updated for this session only. '
        'Changes are not stored permanently.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cancel displays discarded changes confirmation', (
    WidgetTester tester,
  ) async {
    await openAvailabilityScreen(tester);

    await tester.ensureVisible(find.text('Cancel changes'));
    await tester.tap(find.text('Cancel changes'));
    await tester.pump();

    expect(find.text('Unsaved changes discarded.'), findsOneWidget);
  });
}
