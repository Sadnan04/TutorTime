import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/providers/slot_scope.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';

void main() {
  late SlotProvider provider;

  setUp(() {
    provider = SlotProvider(
      availabilityRepository: InMemoryAvailabilityRepository(),
      tutorRepository: InMemoryTutorRepository(),
      slotGenerationService: SlotGenerationService(),
    );
  });

  tearDown(() {
    provider.dispose();
  });

  group('SlotScope', () {
    testWidgets('maybeOf returns the provider inside SlotScope', (
      tester,
    ) async {
      SlotProvider? foundProvider;

      await tester.pumpWidget(
        SlotScope(
          notifier: provider,
          child: Builder(
            builder: (context) {
              foundProvider = SlotScope.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(foundProvider, same(provider));
    });

    testWidgets('of returns the provider inside SlotScope', (tester) async {
      SlotProvider? foundProvider;

      await tester.pumpWidget(
        SlotScope(
          notifier: provider,
          child: Builder(
            builder: (context) {
              foundProvider = SlotScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(foundProvider, same(provider));
    });

    testWidgets('maybeOf returns null outside SlotScope', (tester) async {
      SlotProvider? foundProvider;

      await tester.pumpWidget(
        Builder(
          builder: (context) {
            foundProvider = SlotScope.maybeOf(context);
            return const SizedBox();
          },
        ),
      );

      expect(foundProvider, isNull);
    });

    testWidgets('rebuilds dependent widgets when provider notifies', (
      tester,
    ) async {
      await provider.generateSlots(
        tutorId: 'missing-tutor',
        now: DateTime.utc(2026, 12, 2),
      );

      expect(provider.errorMessage, isNotNull);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SlotScope(
            notifier: provider,
            child: Builder(
              builder: (context) {
                final error = SlotScope.of(context).errorMessage;
                return Text(error ?? 'No error');
              },
            ),
          ),
        ),
      );

      expect(find.textContaining('Tutor profile not found'), findsOneWidget);

      provider.clearError();
      await tester.pump();

      expect(find.text('No error'), findsOneWidget);
    });
  });
}
