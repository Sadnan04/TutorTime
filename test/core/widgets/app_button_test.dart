import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_button.dart';

void main() {
  Widget buildTestWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('AppButton', () {
    testWidgets('displays primary button label', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(AppButton(label: 'Continue', onPressed: () {})),
      );
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('responds to tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildTestWidget(
          AppButton(label: 'Continue', onPressed: () => tapped = true),
        ),
      );
      await tester.tap(find.text('Continue'));
      expect(tapped, isTrue);
    });

    testWidgets('renders all button variants', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AppButton(label: 'Primary', onPressed: () {}),
                AppButton(
                  label: 'Secondary',
                  onPressed: () {},
                  variant: AppButtonVariant.secondary,
                ),
                AppButton(
                  label: 'Text',
                  onPressed: () {},
                  variant: AppButtonVariant.text,
                ),
                AppButton(
                  label: 'Delete',
                  onPressed: () {},
                  variant: AppButtonVariant.destructive,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Primary'), findsOneWidget);
      expect(find.text('Secondary'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('shows progress indicator while loading', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          AppButton(label: 'Saving', onPressed: () {}, isLoading: true),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Saving'), findsNothing);
    });

    testWidgets('disabled button does not respond to tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildTestWidget(AppButton(label: 'Disabled', onPressed: null)),
      );
      await tester.tap(find.text('Disabled'));
      expect(tapped, isFalse);
    });

    testWidgets('loading button does not invoke its callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildTestWidget(
          AppButton(
            label: 'Saving',
            onPressed: () => tapped = true,
            isLoading: true,
          ),
        ),
      );
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
      await tester.tap(find.byType(ElevatedButton));
      expect(tapped, isFalse);
    });

    testWidgets('expanded button fills available width', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: AppButton(
                label: 'Full Width',
                onPressed: () {},
                isExpanded: true,
              ),
            ),
          ),
        ),
      );
      final buttonSize = tester.getSize(find.byType(ElevatedButton));
      expect(buttonSize.width, 300);
    });
  });
}
