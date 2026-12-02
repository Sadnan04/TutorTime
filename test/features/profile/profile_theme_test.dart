import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/theme/app_theme.dart';
import 'package:tutortime/features/profile/presentation/screens/student_profile_screen.dart';
import 'package:tutortime/features/profile/presentation/screens/tutor_profile_screen.dart';

Future<Widget> buildTestApp({
  required ThemeData theme,
  required String role,
}) async {
  final auth = AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: InMemoryStudentRepository(),
    tutorRepository: InMemoryTutorRepository(),
  );

  final isTutor = role == 'Tutor';
  final name = isTutor ? 'Rayhanul Islam' : 'Taylor Student';

  await auth.register(
    name: name,
    email: isTutor ? 'tutor@example.com' : 'student@example.com',
    password: 'password123',
    role: role,
  );

  return MaterialApp(
    theme: theme,
    home: AuthScope(
      notifier: auth,
      child: Scaffold(
        body: isTutor
            ? const TutorProfileScreen()
            : const StudentProfileScreen(),
      ),
    ),
  );
}

void main() {
  testWidgets('Student profile renders with light theme', (tester) async {
    await tester.pumpWidget(
      await buildTestApp(theme: AppTheme.light, role: 'Student'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taylor Student'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Taylor Student').first)).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Student profile renders with dark theme', (tester) async {
    await tester.pumpWidget(
      await buildTestApp(theme: AppTheme.dark, role: 'Student'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Taylor Student'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Taylor Student').first)).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tutor profile renders with light theme', (tester) async {
    await tester.pumpWidget(
      await buildTestApp(theme: AppTheme.light, role: 'Tutor'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Rayhanul Islam').first)).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tutor profile renders with dark theme', (tester) async {
    await tester.pumpWidget(
      await buildTestApp(theme: AppTheme.dark, role: 'Tutor'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rayhanul Islam'), findsNWidgets(2));
    expect(
      Theme.of(tester.element(find.text('Rayhanul Islam').first)).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
