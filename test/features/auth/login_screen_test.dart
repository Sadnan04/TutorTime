import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/auth/presentation/screens/login_screen.dart';
import 'package:tutortime/features/auth/presentation/screens/registration_screen.dart';

void main() {
  Widget buildTestApp() {
    return const MaterialApp(home: LoginScreen());
  }

  testWidgets('displays login fields and prototype notice', (tester) async {
    await tester.pumpWidget(buildTestApp());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(
      find.textContaining('real authentication is not available'),
      findsOneWidget,
    );
    expect(find.text('Forgot Password?'), findsOneWidget);
  });

  testWidgets('validates empty email and password', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('validates malformed email', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.enterText(find.byType(TextFormField).first, 'invalid-email');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('toggles password visibility', (tester) async {
    await tester.pumpWidget(buildTestApp());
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

  testWidgets('valid credentials show prototype notice instead of signing in', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.enterText(
      find.byType(TextFormField).first,
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pumpAndSettle();

    expect(
      find.text('Authentication is not available in this prototype yet.'),
      findsOneWidget,
    );
    expect(find.byType(RegistrationScreen), findsNothing);
  });

  testWidgets('forgot password displays a future availability notice', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(
      find.text('Password recovery will be available in a future update.'),
      findsOneWidget,
    );
  });
}
