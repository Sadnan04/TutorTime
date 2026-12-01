import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/tutor_discovery/presentation/screens/tutor_discovery_screen.dart';

void main() {
  Widget createTestWidget() {
    return const MaterialApp(home: Scaffold(body: TutorDiscoveryScreen()));
  }

  testWidgets('displays the discovery screen and tutor cards', (tester) async {
    await tester.pumpWidget(createTestWidget());

    expect(find.text('Discover tutors'), findsOneWidget);
    expect(find.text('Search tutors', findRichText: true), findsOneWidget);
    expect(find.text('Rayhanul Islam'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
  });

  testWidgets('searches tutors by name', (tester) async {
    await tester.pumpWidget(createTestWidget());

    await tester.enterText(find.byType(TextFormField), 'Rayhanul');
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsNothing);
  });

  testWidgets('searches tutors by subject', (tester) async {
    await tester.pumpWidget(createTestWidget());

    await tester.enterText(find.byType(TextFormField), 'Java');
    await tester.pumpAndSettle();

    expect(find.text('Tanvir Ahmed'), findsOneWidget);
    expect(find.text('Rayhanul Islam'), findsNothing);
  });

  testWidgets('filters tutors by selected subject', (tester) async {
    await tester.pumpWidget(createTestWidget());

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mahmud Hasan'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Mahmud Hasan'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsNothing);
    expect(find.text('Tanvir Ahmed'), findsNothing);
    expect(find.text('Farhana Rahman'), findsNothing);
    expect(find.text('Samia Akter'), findsNothing);
  });

  testWidgets('shows an empty state when no tutors match', (tester) async {
    await tester.pumpWidget(createTestWidget());

    await tester.enterText(find.byType(TextFormField), 'NoSuchTutor');
    await tester.pumpAndSettle();

    expect(find.text('No tutors found'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('clears the search and restores tutor results', (tester) async {
    await tester.pumpWidget(createTestWidget());

    await tester.enterText(find.byType(TextFormField), 'Java');
    await tester.pumpAndSettle();
    expect(find.text('Tanvir Ahmed'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
  });

  testWidgets('opens tutor details and navigates to booking selection', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    await tester.tap(find.text('Rayhanul Islam'));
    await tester.pumpAndSettle();

    expect(find.text('Tutor details'), findsOneWidget);
    expect(find.text('About the tutor'), findsOneWidget);
    expect(find.text('Session information'), findsOneWidget);
    expect(find.text('60 minutes'), findsOneWidget);
    expect(find.text('Hourly note (informational only)'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue to booking'));
    await tester.tap(find.text('Continue to booking'));
    await tester.pumpAndSettle();

    expect(find.text('Select a session'), findsOneWidget);
    expect(find.text('Choose a date'), findsOneWidget);
    expect(find.text('Available sample times'), findsOneWidget);
    expect(find.text('Rayhanul Islam'), findsOneWidget);
  });
  testWidgets('clears the selected subject filter and restores all tutors', (
    tester,
  ) async {
    await tester.pumpWidget(createTestWidget());

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mathematics').last);
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsNothing);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('All subjects'), findsOneWidget);
    expect(find.text('Rayhanul Islam'), findsOneWidget);
    expect(find.text('Nusrat Jahan'), findsOneWidget);
  });
}
