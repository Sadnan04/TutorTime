import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_section_header.dart';

void main() {
  group('AppSectionHeader', () {
    testWidgets('displays section title', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppSectionHeader(title: 'Available Tutors')),
        ),
      );
      expect(find.text('Available Tutors'), findsOneWidget);
    });

    testWidgets('displays optional subtitle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppSectionHeader(
              title: 'My Bookings',
              subtitle: 'Your upcoming tutoring sessions',
            ),
          ),
        ),
      );
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('Your upcoming tutoring sessions'), findsOneWidget);
    });

    testWidgets('displays optional trailing widget', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppSectionHeader(
              title: 'Popular Tutors',
              trailing: TextButton(onPressed: () {}, child: Text('See all')),
            ),
          ),
        ),
      );
      expect(find.text('See all'), findsOneWidget);
    });

    testWidgets('works without subtitle and trailing widget', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppSectionHeader(title: 'Dashboard')),
        ),
      );
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });
  });
}
