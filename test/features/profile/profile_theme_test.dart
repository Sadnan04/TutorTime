import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/theme/app_theme.dart';
import 'package:tutortime/features/profile/presentation/screens/student_profile_screen.dart';
import 'package:tutortime/features/profile/presentation/screens/tutor_profile_screen.dart';

void main() {
  testWidgets('Student profile renders with light theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: StudentProfileScreen()),
      ),
    );

    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Student profile renders with dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: StudentProfileScreen()),
      ),
    );

    expect(find.text('Sadnan'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Sadnan').first)).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tutor profile renders with light theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: TutorProfileScreen()),
      ),
    );

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tutor profile renders with dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: TutorProfileScreen()),
      ),
    );

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Rayhanul Islam').first)).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
