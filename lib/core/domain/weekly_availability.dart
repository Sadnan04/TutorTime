import 'package:flutter/foundation.dart';

import 'availability_interval.dart';

@immutable
class WeeklyAvailability {
  const WeeklyAvailability({
    required this.tutorId,
    required this.dayOfWeek,
    required this.intervals,
    required this.timeZoneId,
  });

  final String tutorId;
  final int dayOfWeek;
  final List<AvailabilityInterval> intervals;
  final String timeZoneId;
}
