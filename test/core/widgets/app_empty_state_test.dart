import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_empty_state.dart';

void main() {
  group('AppEmptyState', () {
    testWidgets('displays title and message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppEmptyState(
              title: 'No bookings yet',
              message: 'Your upcoming sessions will appear here.',
            ),
          ),
        ),
      );

      expect(find.text('No bookings yet'), findsOneWidget);
      expect(
        find.text('Your upcoming sessions will appear here.'),
        findsOneWidget,
      );
    });

    testWidgets('displays the default icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppEmptyState(title: 'Empty', message: 'Nothing here'),
          ),
        ),
      );

      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });

    testWidgets('displays a custom icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppEmptyState(
              title: 'No tutors',
              message: 'Try again later.',
              icon: Icons.school_outlined,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.school_outlined), findsOneWidget);
    });

    testWidgets('shows and handles an optional action', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppEmptyState(
              title: 'No bookings',
              message: 'Find a tutor to get started.',
              actionLabel: 'Find tutors',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Find tutors'));
      expect(tapped, isTrue);
    });

    testWidgets('hides action when callback is missing', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppEmptyState(
              title: 'No bookings',
              message: 'Nothing to show.',
              actionLabel: 'Find tutors',
            ),
          ),
        ),
      );

      expect(find.text('Find tutors'), findsNothing);
    });
  });
}
