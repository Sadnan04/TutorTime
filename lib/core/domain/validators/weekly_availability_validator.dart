import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../weekly_availability.dart';

class WeeklyAvailabilityValidator {
  const WeeklyAvailabilityValidator._();

  static bool _timeZonesInitialized = false;

  static void _ensureTimeZonesInitialized() {
    if (_timeZonesInitialized) return;
    timezone_data.initializeTimeZones();
    _timeZonesInitialized = true;
  }

  /// Returns whether [timeZoneId] is a recognized IANA timezone identifier.
  static bool isValidIanaTimeZone(String timeZoneId) {
    final trimmed = timeZoneId.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed == 'UTC') return true;

    _ensureTimeZonesInitialized();
    try {
      tz.getLocation(trimmed);
      return true;
    } on tz.LocationNotFoundException {
      return false;
    }
  }

  static void validate(WeeklyAvailability availability) {
    if (availability.tutorId.trim().isEmpty) {
      throw ArgumentError('Tutor ID is required.');
    }

    if (availability.dayOfWeek < DateTime.monday ||
        availability.dayOfWeek > DateTime.sunday) {
      throw ArgumentError('Day of week must be between 1 and 7.');
    }

    final trimmedTimeZone = availability.timeZoneId.trim();
    if (trimmedTimeZone.isEmpty) {
      throw ArgumentError('Timezone ID is required.');
    }

    if (!isValidIanaTimeZone(trimmedTimeZone)) {
      throw ArgumentError('Timezone ID must be a valid IANA timezone.');
    }

    final intervals = availability.intervals;

    for (final interval in intervals) {
      if (interval.startMinute < 0 ||
          interval.endMinute > 24 * 60 ||
          interval.startMinute >= interval.endMinute) {
        throw ArgumentError(
          'Availability intervals must have valid start and end times.',
        );
      }
    }

    final sortedIntervals = [...intervals]
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

    for (var index = 1; index < sortedIntervals.length; index++) {
      final previous = sortedIntervals[index - 1];
      final current = sortedIntervals[index];

      if (previous.endMinute > current.startMinute) {
        throw ArgumentError('Availability intervals must not overlap.');
      }
    }
  }
}
