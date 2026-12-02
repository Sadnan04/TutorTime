import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/providers/availability_provider.dart';
import 'package:tutortime/core/providers/availability_scope.dart';

void main() {
  late AvailabilityProvider provider;

  setUp(() {
    provider = AvailabilityProvider(InMemoryAvailabilityRepository());
  });

  tearDown(() {
    provider.dispose();
  });

  group('AvailabilityScope', () {
    testWidgets('maybeOf returns the provider inside AvailabilityScope', (
      tester,
    ) async {
      AvailabilityProvider? foundProvider;

      await tester.pumpWidget(
        AvailabilityScope(
          notifier: provider,
          child: Builder(
            builder: (context) {
              foundProvider = AvailabilityScope.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(foundProvider, same(provider));
    });

    testWidgets('of returns the provider inside AvailabilityScope', (
      tester,
    ) async {
      AvailabilityProvider? foundProvider;

      await tester.pumpWidget(
        AvailabilityScope(
          notifier: provider,
          child: Builder(
            builder: (context) {
              foundProvider = AvailabilityScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(foundProvider, same(provider));
    });

    testWidgets('maybeOf returns null outside AvailabilityScope', (
      tester,
    ) async {
      AvailabilityProvider? foundProvider;

      await tester.pumpWidget(
        Builder(
          builder: (context) {
            foundProvider = AvailabilityScope.maybeOf(context);
            return const SizedBox();
          },
        ),
      );

      expect(foundProvider, isNull);
    });

    testWidgets('rebuilds dependent widgets when provider notifies', (
      tester,
    ) async {
      await provider.saveTimeOff(
        TimeOff(
          id: '',
          tutorId: 'tutor-001',
          startAt: DateTime.utc(2027, 2, 1),
          endAt: DateTime.utc(2027, 2, 2),
        ),
      );

      expect(provider.errorMessage, isNotNull);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: AvailabilityScope(
            notifier: provider,
            child: Builder(
              builder: (context) {
                final error = AvailabilityScope.of(context).errorMessage;
                return Text(error ?? 'No error');
              },
            ),
          ),
        ),
      );

      expect(
        find.text('Time-off ID and tutor ID are required.'),
        findsOneWidget,
      );

      provider.clearError();
      await tester.pump();

      expect(find.text('No error'), findsOneWidget);
    });
  });
}
