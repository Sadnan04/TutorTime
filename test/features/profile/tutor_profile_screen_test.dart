import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/profile/presentation/screens/tutor_profile_screen.dart';

void main() {
  Widget buildTestApp() {
    return const MaterialApp(home: Scaffold(body: TutorProfileScreen()));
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

  testWidgets('displays tutor profile details and sessions taught', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Tutor'), findsNWidgets(2));
    expect(find.text('Mathematics, Physics'), findsOneWidget);
    expect(find.textContaining('I enjoy helping students'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Sessions taught'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(
      find.text('Please contact me to discuss session arrangements.'),
      findsOneWidget,
    );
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

  testWidgets('edits and saves tutor profile information', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Taylor Tutor');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Computer Science, Java',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'I teach programming to beginners.',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'Flexible session arrangements.',
    );

    await tester.ensureVisible(find.text('Save changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Taylor Tutor'), findsNWidgets(2));
    expect(find.text('Computer Science, Java'), findsOneWidget);
    expect(find.text('I teach programming to beginners.'), findsOneWidget);
    expect(find.text('Flexible session arrangements.'), findsOneWidget);
    expect(
      find.text('Tutor profile updated for this session only.'),
      findsOneWidget,
    );
  });

  testWidgets('allows selecting a 30-minute session duration', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    final thirtyMinuteOption = find.descendant(
      of: find.byType(SegmentedButton<int>),
      matching: find.text('30 minutes'),
    );
    await tester.ensureVisible(thirtyMinuteOption);
    await tester.pumpAndSettle();
    await tester.tap(thirtyMinuteOption);
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      contains(30),
    );
  });

  testWidgets('validates required tutor fields', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    for (var index = 0; index < 3; index++) {
      await tester.enterText(find.byType(TextFormField).at(index), ' ');
    }

    await tapVisibleButton(tester, 'Save changes');

    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Please add at least one subject.'), findsOneWidget);
    expect(find.text('Please add a short biography.'), findsOneWidget);
  });

  testWidgets('clears validation errors after valid values are entered', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    for (var index = 0; index < 3; index++) {
      await tester.enterText(find.byType(TextFormField).at(index), ' ');
    }
    await tapVisibleButton(tester, 'Save changes');

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Rayhanul Islam Updated',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Mathematics');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'I teach mathematics.',
    );
    await tapVisibleButton(tester, 'Save changes');

    expect(find.text('Please enter your name.'), findsNothing);
    expect(find.text('Please add at least one subject.'), findsNothing);
    expect(find.text('Please add a short biography.'), findsNothing);
    expect(
      find.text('Tutor profile updated for this session only.'),
      findsOneWidget,
    );
  });

  testWidgets('cancel discards unsaved tutor profile changes', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await openEditForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), 'Unsaved Tutor');
    await tester.enterText(find.byType(TextFormField).at(1), 'Unsaved Subject');

    final thirtyMinuteOption = find.descendant(
      of: find.byType(SegmentedButton<int>),
      matching: find.text('30 minutes'),
    );
    await tester.ensureVisible(thirtyMinuteOption);
    await tester.pumpAndSettle();
    await tester.tap(thirtyMinuteOption);
    await tester.pumpAndSettle();

    await tapVisibleButton(tester, 'Cancel');

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(find.text('Mathematics, Physics'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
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

  testWidgets('explains that tutor profile changes are not persistent', (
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
  testWidgets('scrolls tutor profile when swiped upward', (tester) async {
    await tester.pumpWidget(buildTestApp());

    final scrollView = find.byType(SingleChildScrollView);
    final hourlyNote = find.text('Hourly note');
    final positionBefore = tester.getTopLeft(hourlyNote).dy;

    await tester.drag(scrollView, const Offset(0, -500));
    await tester.pumpAndSettle();

    final positionAfter = tester.getTopLeft(hourlyNote).dy;
    expect(positionAfter, lessThan(positionBefore));
  });
}
