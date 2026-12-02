import '../weekly_availability.dart';

class WeeklyAvailabilityValidator {
  const WeeklyAvailabilityValidator._();

  static void validate(WeeklyAvailability availability) {
    if (availability.tutorId.trim().isEmpty) {
      throw ArgumentError('Tutor ID is required.');
    }

    if (availability.dayOfWeek < DateTime.monday ||
        availability.dayOfWeek > DateTime.sunday) {
      throw ArgumentError('Day of week must be between 1 and 7.');
    }

    if (availability.timeZoneId.trim().isEmpty) {
      throw ArgumentError('Timezone ID is required.');
    }

    final intervals = availability.intervals;

    for (final interval in intervals) {
      if (interval.startMinute < 0 ||
          interval.endMinute > 24 * 60 ||
          interval.startMinute >= interval.endMinute) {
        throw ArgumentError('Availability intervals must have valid start and end times.');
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
