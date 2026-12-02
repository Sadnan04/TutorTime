import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/core/providers/auth_scope.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/providers/tutor_discovery_scope.dart';
import 'package:tutortime/features/tutor_discovery/data/tutor_discovery_service.dart';
import 'package:tutortime/features/tutor_discovery/tutor_discovery_provider.dart';
import 'package:tutortime/features/auth/presentation/screens/login_screen.dart';
import 'package:tutortime/features/navigation/presentation/screens/student_dashboard_screen.dart';

AuthProvider createTestAuthProvider() {
  return AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: InMemoryStudentRepository(),
    tutorRepository: InMemoryTutorRepository(),
  );
}

TutorDiscoveryProvider createTestTutorDiscoveryProvider() {
  final tutorRepository = InMemoryTutorRepository();
  for (final profile in SeedData.tutorProfiles) {
    tutorRepository.saveTutorProfile(profile);
  }
  return TutorDiscoveryProvider(
    TutorDiscoveryService(
      tutorRepository: tutorRepository,
      users: SeedData.users,
    ),
  );
}

Widget buildTestApp(AuthProvider authProvider) {
  return AuthScope(
    notifier: authProvider,
    child: TutorDiscoveryScope(
      notifier: createTestTutorDiscoveryProvider(),
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

void main() {
  testWidgets('displays login fields', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Forgot Password?'), findsOneWidget);
  });

  testWidgets('validates empty email and password', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    final loginButton = find.widgetWithText(ElevatedButton, 'Login');

    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('validates malformed email', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(find.byType(TextFormField).first, 'invalid-email');

    final loginButton = find.widgetWithText(ElevatedButton, 'Login');

    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('toggles password visibility', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    final passwordField = tester.widget<EditableText>(
      find.byType(EditableText).last,
    );

    expect(passwordField.obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();

    final visiblePasswordField = tester.widget<EditableText>(
      find.byType(EditableText).last,
    );

    expect(visiblePasswordField.obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('valid credentials sign in successfully', (tester) async {
    final authProvider = createTestAuthProvider();

    await authProvider.register(
      name: 'Alex Student',
      email: 'student@example.com',
      password: 'password123',
      role: 'student',
    );

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(
      find.byType(TextFormField).first,
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password123');

    final loginButton = find.widgetWithText(ElevatedButton, 'Login');

    await tester.ensureVisible(loginButton);
    await tester.pumpAndSettle();
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(authProvider.isAuthenticated, isTrue);
    expect(authProvider.currentUser?.email, 'student@example.com');
    expect(find.byType(StudentDashboardScreen), findsOneWidget);
  });

  testWidgets('forgot password displays a future availability notice', (
    tester,
  ) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(
      find.text('Password recovery will be available in a future update.'),
      findsOneWidget,
    );
  });
}
