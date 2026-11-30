import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';

void main() {
  testWidgets('Student dashboard starts on Home', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
    expect(find.text('Student Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Student!'), findsOneWidget);
  });

  testWidgets('Selecting Find Tutors changes the selected tab', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);
    expect(find.text('Find Tutors'), findsOneWidget);
    expect(find.text('Discover tutors'), findsOneWidget);
  });

  testWidgets('Android Back from another tab returns to Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    expect(find.text('Student Dashboard'), findsOneWidget);
  });
}
