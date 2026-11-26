import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/navigation/presentation/widgets/dashboard_shell.dart';

void main() {
  testWidgets('Dashboard preserves state when switching tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardShell(
          title: 'State Test',
          destinations: const [
            DashboardDestination(
              label: 'Home',
              icon: Icons.home_outlined,
              selectedIcon: Icons.home,
              page: _CounterPage(),
            ),
            DashboardDestination(
              label: 'Schedule',
              icon: Icons.calendar_today_outlined,
              selectedIcon: Icons.calendar_today,
              page: Center(child: Text('Second Tab')),
            ),
            DashboardDestination(
              label: 'Availability',
              icon: Icons.schedule_outlined,
              selectedIcon: Icons.schedule,
              page: Center(child: Text('Third Tab')),
            ),
            DashboardDestination(
              label: 'Profile',
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              page: Center(child: Text('Fourth Tab')),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Count: 0'), findsOneWidget);

    await tester.tap(find.text('Increment'));
    await tester.pump();
    expect(find.text('Count: 1'), findsOneWidget);

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Second Tab'), findsOneWidget);

    await tester.tap(find.byType(NavigationDestination).at(0));
    await tester.pumpAndSettle();
    expect(find.text('Count: 1'), findsOneWidget);
  });
}

class _CounterPage extends StatefulWidget {
  const _CounterPage();

  @override
  State<_CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<_CounterPage> {
  int count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Count: $count'),
          ElevatedButton(
            onPressed: () => setState(() => count++),
            child: const Text('Increment'),
          ),
        ],
      ),
    );
  }
}
