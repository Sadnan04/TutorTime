import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/widgets/app_card.dart';

void main() {
  group('AppCard', () {
    testWidgets('displays its child content', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Tutor profile'))),
        ),
      );
      expect(find.text('Tutor profile'), findsOneWidget);
    });

    testWidgets('responds to tap when onTap is provided', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              onTap: () => tapped = true,
              child: Text('Tap this card'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Tap this card'));
      expect(tapped, isTrue);
    });

    testWidgets('does not trigger a callback when onTap is null', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Static card'))),
        ),
      );
      final inkWell = tester.widget<InkWell>(find.byType(InkWell));
      expect(inkWell.onTap, isNull);
    });

    testWidgets('accepts custom padding', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppCard(
              padding: const EdgeInsets.all(32),
              child: Text('Custom padding'),
            ),
          ),
        ),
      );
      final padding = tester.widget<Padding>(
        find
            .ancestor(
              of: find.text('Custom padding'),
              matching: find.byType(Padding),
            )
            .first,
      );
      expect(padding.padding, const EdgeInsets.all(32));
    });

    testWidgets('renders inside a Material Card', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AppCard(child: Text('Material surface'))),
        ),
      );
      expect(find.byType(Card), findsOneWidget);
    });
  });
}
