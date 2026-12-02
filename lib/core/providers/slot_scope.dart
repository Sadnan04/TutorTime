import 'package:flutter/widgets.dart';

import '../../features/booking/slot_provider.dart';

class SlotScope extends InheritedNotifier<SlotProvider> {
  const SlotScope({
    super.key,
    required SlotProvider notifier,
    required super.child,
  }) : super(notifier: notifier);

  static SlotProvider? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<SlotScope>()?.notifier;
  }

  static SlotProvider of(BuildContext context) {
    final provider = maybeOf(context);
    assert(provider != null, 'SlotScope not found in widget tree.');
    return provider!;
  }
}
