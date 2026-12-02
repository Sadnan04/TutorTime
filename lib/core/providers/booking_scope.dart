import 'package:flutter/widgets.dart';

import 'booking_provider.dart';

class BookingScope extends InheritedNotifier<BookingProvider> {
  const BookingScope({
    super.key,
    required BookingProvider notifier,
    required super.child,
  }) : super(notifier: notifier);

  static BookingProvider? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BookingScope>()
        ?.notifier;
  }

  static BookingProvider of(BuildContext context) {
    final provider = maybeOf(context);
    assert(provider != null, 'BookingScope not found in widget tree.');
    return provider!;
  }
}
