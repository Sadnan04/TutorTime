
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/providers/auth_provider.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('TutorTime displays the welcome screen', (
    WidgetTester tester,
  ) async {
    final authProvider = AuthProvider(
      authRepository: InMemoryAuthRepository(),
      studentRepository: InMemoryStudentRepository(),
      tutorRepository: InMemoryTutorRepository(),
    );

    await tester.pumpWidget(
      TutorTimeApp(authProvider: authProvider),
    );

    expect(find.text('TutorTime'), findsOneWidget);
    expect(find.text('Welcome to TutorTime'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Continue as Student'), findsNothing);
    expect(find.text('Continue as Tutor'), findsNothing);
  });
}
