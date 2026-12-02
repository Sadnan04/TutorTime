
import 'package:flutter/widgets.dart';

import 'auth_provider.dart';

class AuthScope extends InheritedNotifier<AuthProvider> {
  const AuthScope({
    super.key,
    required AuthProvider notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AuthProvider? maybeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    return scope?.notifier;
  }

  static AuthProvider of(BuildContext context) {
    final scope = maybeOf(context);

    assert(scope != null, 'AuthScope not found in widget tree.');

    return scope!;
  }
}
