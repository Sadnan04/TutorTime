import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/profile/presentation/screens/student_profile_screen.dart';

void main() {
  Widget buildTestApp() {
    return const MaterialApp(home: Scaffold(body: StudentProfileScreen()));
  }

  Future<void> openEditForm(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisibleButton(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('displays student name, role and sessions booked', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(find.text('Student'), findsNWidgets(2));
    expect(find.text('Sessions booked'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('shows photo placeholder and simulated selection feedback', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.byType(CircleAvatar), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Choose profile photo'));
    await tester.pumpAndSettle();

    expect(find.text('Photo selection is a UI preview only.'), findsOneWidget);
  });

  testWidgets('edits and saves the student name', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).first, 'Taylor Student');
    await tapVisibleButton(tester, 'Save changes');

    expect(find.text('Taylor Student'), findsNWidgets(2));
    expect(find.text('Profile updated for this session only.'), findsOneWidget);
    expect(find.text('Sadnan'), findsNothing);
  });

  testWidgets('validates an empty student name', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tapVisibleButton(tester, 'Save changes');

    expect(find.text('Please enter your name.'), findsOneWidget);
  });

  testWidgets('validates a name shorter than two characters', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).first, 'A');
    await tapVisibleButton(tester, 'Save changes');

    expect(
      find.text('Name must contain at least 2 characters.'),
      findsOneWidget,
    );
  });

  testWidgets('cancel discards unsaved student name changes', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).first, 'Unsaved Name');
    await tapVisibleButton(tester, 'Cancel');

    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(find.text('Unsaved Name'), findsNothing);
    expect(find.text('Changes discarded.'), findsOneWidget);
  });

  testWidgets('shows prototype logout feedback', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tapVisibleButton(tester, 'Log out');

    expect(
      find.text(
        'Logout is a prototype action. Authentication is not connected yet.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('explains that profile changes are not persistent', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(
      find.text(
        'Prototype profile: changes are not saved to an account or database.',
      ),
      findsOneWidget,
    );
  });
}
