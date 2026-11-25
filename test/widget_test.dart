import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/main.dart';

void main() {
  testWidgets('TutorTime welcome screen displays correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TutorTimeApp());

    expect(find.text('TutorTime'), findsOneWidget);
    expect(find.text('Welcome to TutorTime'), findsOneWidget);
    expect(find.text('Learn together. Grow together.'), findsOneWidget);
    expect(find.text('Getting Started'), findsOneWidget);
  });
}
