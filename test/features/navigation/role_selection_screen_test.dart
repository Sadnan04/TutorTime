import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('Student selection opens the student dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TutorTimeApp());

    await tester.tap(find.text('Continue as Student'));
    await tester.pumpAndSettle();

    expect(find.text('Student Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Student!'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
  });

  testWidgets('Tutor selection opens the tutor dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TutorTimeApp());

    await tester.ensureVisible(find.text('Continue as Tutor'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue as Tutor'));
    await tester.pumpAndSettle();

    expect(find.text('Tutor Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Tutor!'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
  });
}
