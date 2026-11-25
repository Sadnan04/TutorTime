import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_error_state.dart';

void main() {
  group('AppErrorState', () {
    testWidgets('displays the default title and message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppErrorState(message: 'Unable to load tutors.'),
          ),
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Unable to load tutors.'), findsOneWidget);
    });

    testWidgets('displays a custom title', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppErrorState(
              title: 'Network error',
              message: 'Check your connection.',
            ),
          ),
        ),
      );

      expect(find.text('Network error'), findsOneWidget);
    });

    testWidgets('displays an error icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppErrorState(message: 'An error occurred.')),
        ),
      );

      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets('shows and handles retry action', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppErrorState(
              message: 'Please try again.',
              onRetry: () => retried = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });

    testWidgets('supports a custom retry label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppErrorState(
              message: 'Please try again.',
              onRetry: () {},
              retryLabel: 'Reload',
            ),
          ),
        ),
      );

      expect(find.text('Reload'), findsOneWidget);
    });

    testWidgets('hides retry action when callback is missing', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppErrorState(message: 'Please try again.')),
        ),
      );

      expect(find.text('Try again'), findsNothing);
    });
  });
}
