import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/tutor_dashboard_screen.dart';

void main() {
  testWidgets('Student Profile destination displays Sadnan', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(find.text('Student'), findsNWidgets(2));
    expect(find.text('Sessions booked'), findsOneWidget);
  });

  testWidgets('Tutor Profile destination displays Rayhanul Islam', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TutorDashboardScreen()));

    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Tutor'), findsNWidgets(2));
    expect(find.text('Sessions taught'), findsOneWidget);
  });
}
