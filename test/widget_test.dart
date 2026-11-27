import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('TutorTime displays the welcome screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TutorTimeApp());

    expect(find.text('TutorTime'), findsOneWidget);
    expect(find.text('Welcome to TutorTime'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.textContaining('Prototype mode'), findsOneWidget);
    expect(find.text('Continue as Student'), findsNothing);
    expect(find.text('Continue as Tutor'), findsNothing);
  });
}
