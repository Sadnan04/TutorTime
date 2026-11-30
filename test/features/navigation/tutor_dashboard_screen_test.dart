import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';

void main() {
  testWidgets('Tutor dashboard displays its four destinations', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TutorDashboardScreen()));

    expect(find.text('Tutor Dashboard'), findsOneWidget);
    expect(find.text('Welcome, Tutor!'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 0);
  });

  testWidgets('Tutor can select Schedule', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: TutorDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 1);
    expect(find.text('Tutor Schedule'), findsOneWidget);
  });

  testWidgets('Tutor can select Availability', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: TutorDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );

    expect(navigationBar.selectedIndex, 2);
    expect(find.text('Weekly availability'), findsOneWidget);
    expect(find.text('Planned time off'), findsOneWidget);
  });
}
