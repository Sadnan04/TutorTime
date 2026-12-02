import 'package:flutter/widgets.dart';

import 'availability_provider.dart';

class AvailabilityScope extends InheritedNotifier<AvailabilityProvider> {
  const AvailabilityScope({
    super.key,
    required AvailabilityProvider notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AvailabilityProvider? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AvailabilityScope>()
        ?.notifier;
  }

  static AvailabilityProvider of(BuildContext context) {
    final provider = maybeOf(context);
    assert(provider != null, 'AvailabilityScope not found in widget tree.');
    return provider!;
  }
}
