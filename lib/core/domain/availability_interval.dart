import 'package:flutter/foundation.dart';

@immutable
class AvailabilityInterval {
  const AvailabilityInterval({
    required this.startMinute,
    required this.endMinute,
  });

  final int startMinute;
  final int endMinute;
}
