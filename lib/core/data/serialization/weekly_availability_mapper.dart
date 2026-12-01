import '../../domain/availability_interval.dart';
import '../../domain/weekly_availability.dart';

class WeeklyAvailabilityMapper {
  const WeeklyAvailabilityMapper._();

  static Map<String, dynamic> toMap(WeeklyAvailability availability) {
    return {
      'tutorId': availability.tutorId,
      'dayOfWeek': availability.dayOfWeek,
      'timeZoneId': availability.timeZoneId,
      'intervals': availability.intervals
          .map(
            (interval) => {
              'startMinute': interval.startMinute,
              'endMinute': interval.endMinute,
            },
          )
          .toList(),
    };
  }

  static WeeklyAvailability fromMap(Map<String, dynamic> map) {
    final rawIntervals = map['intervals'] as List<dynamic>;

    return WeeklyAvailability(
      tutorId: map['tutorId'] as String,
      dayOfWeek: map['dayOfWeek'] as int,
      timeZoneId: map['timeZoneId'] as String,
      intervals: List<AvailabilityInterval>.unmodifiable(
        rawIntervals.map((rawInterval) {
          final interval = Map<String, dynamic>.from(rawInterval as Map);

          return AvailabilityInterval(
            startMinute: interval['startMinute'] as int,
            endMinute: interval['endMinute'] as int,
          );
        }),
      ),
    );
  }
}
