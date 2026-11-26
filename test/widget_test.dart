import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('TutorTime displays the role selection screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TutorTimeApp());

    expect(find.text('TutorTime'), findsOneWidget);
    expect(find.text('Choose your experience'), findsOneWidget);
    expect(find.text('Continue as Student'), findsOneWidget);
    expect(find.text('Continue as Tutor'), findsOneWidget);
    expect(find.textContaining('Prototype mode'), findsOneWidget);
  });
}
