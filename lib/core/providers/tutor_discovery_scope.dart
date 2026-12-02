import 'package:flutter/widgets.dart';

import '../../features/tutor_discovery/tutor_discovery_provider.dart';

class TutorDiscoveryScope extends InheritedNotifier<TutorDiscoveryProvider> {
  const TutorDiscoveryScope({
    super.key,
    required TutorDiscoveryProvider notifier,
    required super.child,
  }) : super(notifier: notifier);

  static TutorDiscoveryProvider? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<
        TutorDiscoveryScope>();
    return scope?.notifier;
  }

  static TutorDiscoveryProvider of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'TutorDiscoveryScope not found in widget tree.');
    return scope!;
  }
}
