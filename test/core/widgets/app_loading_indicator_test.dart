import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_loading_indicator.dart';

void main() {
  group('AppLoadingIndicator', () {
    testWidgets('displays a progress indicator', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppLoadingIndicator())),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('displays an optional message', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppLoadingIndicator(message: 'Please wait')),
        ),
      );

      expect(find.text('Please wait'), findsOneWidget);
    });

    testWidgets('uses a customizable size', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AppLoadingIndicator(size: 48))),
      );

      final indicator = tester.widget<SizedBox>(
        find
            .ancestor(
              of: find.byType(CircularProgressIndicator),
              matching: find.byType(SizedBox),
            )
            .first,
      );

      expect(indicator.width, 48);
      expect(indicator.height, 48);
    });

    testWidgets('exposes an accessible loading label', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppLoadingIndicator(label: 'Loading tutors')),
        ),
      );

      expect(find.bySemanticsLabel('Loading tutors'), findsOneWidget);
    });
  });
}
