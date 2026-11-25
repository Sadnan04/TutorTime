import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_text_field.dart';

void main() {
  Widget buildTestWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(child: child),
        ),
      ),
    );
  }

  group('AppTextField', () {
    testWidgets('displays label, hint and helper text', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const AppTextField(
            label: 'Email address',
            hintText: 'Enter your email',
            helperText: 'Use your university email',
          ),
        ),
      );
      expect(find.text('Email address', findRichText: true), findsOneWidget);
      expect(find.text('Enter your email'), findsOneWidget);
      expect(find.text('Use your university email'), findsOneWidget);
    });

    testWidgets('displays required indicator', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const AppTextField(label: 'Full name', isRequired: true),
        ),
      );
      expect(find.text('Full name *', findRichText: true), findsOneWidget);
    });

    testWidgets('accepts text input and calls onChanged', (tester) async {
      String? entered;
      await tester.pumpWidget(
        buildTestWidget(
          AppTextField(label: 'Name', onChanged: (value) => entered = value),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'Sadnan');
      expect(entered, 'Sadnan');
    });

    testWidgets('validates input and displays error', (tester) async {
      final formKey = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: AppTextField(
                label: 'Email',
                validator: (value) =>
                    value == null || value.isEmpty ? 'Email is required' : null,
              ),
            ),
          ),
        ),
      );
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Email is required'), findsOneWidget);
    });

    testWidgets('password is obscured by default', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const AppTextField(
            label: 'Password',
            obscureText: true,
            showPasswordToggle: true,
          ),
        ),
      );
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.obscureText, isTrue);
    });

    testWidgets('password visibility can be toggled', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const AppTextField(
            label: 'Password',
            obscureText: true,
            showPasswordToggle: true,
          ),
        ),
      );
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.obscureText, isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
    });

    testWidgets('disabled field is not enabled', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(const AppTextField(label: 'Name', enabled: false)),
      );
      final field = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(field.enabled, isFalse);
    });
    testWidgets('field receives keyboard focus when tapped', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(const AppTextField(label: 'Name')),
      );
      await tester.tap(find.byType(TextFormField));
      await tester.pump();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
    });
    testWidgets('exposes its label and required state to semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        buildTestWidget(
          const AppTextField(label: 'Email address', isRequired: true),
        ),
      );
      expect(find.bySemanticsLabel('Email address, required'), findsOneWidget);
      semantics.dispose();
    });
  });
}
