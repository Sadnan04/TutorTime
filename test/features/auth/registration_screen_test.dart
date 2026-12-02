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
import 'package:tutortime/features/auth/presentation/screens/registration_screen.dart';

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
      child: const MaterialApp(home: RegistrationScreen()),
    ),
  );
}

void main() {
  Future<void> submitRegistration(WidgetTester tester) async {
    final button = find.widgetWithText(ElevatedButton, 'Create Account');

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('displays registration fields', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Tutor'), findsOneWidget);
  });

  testWidgets('validates all required fields and role', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));
    await submitRegistration(tester);

    expect(find.text('Full name is required.'), findsOneWidget);
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
    expect(find.text('Please confirm your password.'), findsOneWidget);
    expect(find.text('Please select Student or Tutor.'), findsOneWidget);
  });

  testWidgets('validates malformed email', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Student');
    await tester.enterText(find.byType(TextFormField).at(1), 'invalid-email');

    await submitRegistration(tester);

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('requires a password of at least eight characters', (
    tester,
  ) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(find.byType(TextFormField).at(2), 'short');

    await submitRegistration(tester);

    expect(
      find.text('Password must be at least 8 characters.'),
      findsOneWidget,
    );
  });

  testWidgets('validates that confirmation matches the password', (
    tester,
  ) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'different123');

    await submitRegistration(tester);

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('allows selecting Student or Tutor role', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    final studentChip = find.widgetWithText(ChoiceChip, 'Student');

    await tester.ensureVisible(studentChip);
    await tester.pumpAndSettle();
    await tester.tap(studentChip);
    await tester.pumpAndSettle();

    expect(tester.widget<ChoiceChip>(studentChip).selected, isTrue);

    final tutorChip = find.widgetWithText(ChoiceChip, 'Tutor');

    await tester.ensureVisible(tutorChip);
    await tester.pumpAndSettle();
    await tester.tap(tutorChip);
    await tester.pumpAndSettle();

    expect(tester.widget<ChoiceChip>(tutorChip).selected, isTrue);
    expect(tester.widget<ChoiceChip>(studentChip).selected, isFalse);
  });

  testWidgets('toggles password visibility fields', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    final passwordFields = find.byType(EditableText);

    expect(
      tester.widget<EditableText>(passwordFields.at(2)).obscureText,
      isTrue,
    );
    expect(
      tester.widget<EditableText>(passwordFields.at(3)).obscureText,
      isTrue,
    );

    final firstPasswordToggle = find.byTooltip('Show password').first;

    await tester.ensureVisible(firstPasswordToggle);
    await tester.pumpAndSettle();
    await tester.tap(firstPasswordToggle);
    await tester.pumpAndSettle();

    expect(
      tester.widget<EditableText>(passwordFields.at(2)).obscureText,
      isFalse,
    );
    expect(
      tester.widget<EditableText>(passwordFields.at(3)).obscureText,
      isTrue,
    );
  });

  testWidgets('valid registration creates an account', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Student');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'alex@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');

    final studentChip = find.widgetWithText(ChoiceChip, 'Student');

    await tester.ensureVisible(studentChip);
    await tester.pumpAndSettle();
    await tester.tap(studentChip);
    await tester.pumpAndSettle();

    await submitRegistration(tester);

    expect(authProvider.isAuthenticated, isTrue);
    expect(authProvider.currentUser?.email, 'alex@example.com');
    expect(find.byType(RegistrationScreen), findsNothing);
  });

  testWidgets('Login link opens the login screen', (tester) async {
    final authProvider = createTestAuthProvider();

    await tester.pumpWidget(buildTestApp(authProvider));

    final loginLink = find.text('Login');

    await tester.ensureVisible(loginLink);
    await tester.pumpAndSettle();
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
