import '../../domain/availability_interval.dart';
import '../../domain/repositories/availability_repository.dart';
import '../../domain/time_off.dart';
import '../../domain/weekly_availability.dart';
import '../../domain/validators/weekly_availability_validator.dart';

class InMemoryAvailabilityRepository implements AvailabilityRepository {
  InMemoryAvailabilityRepository({
    Iterable<WeeklyAvailability> initialWeeklyAvailability = const [],
    Iterable<TimeOff> initialTimeOffs = const [],
  }) {
    for (final availability in initialWeeklyAvailability) {
      WeeklyAvailabilityValidator.validate(availability);
      final key = '${availability.tutorId}_${availability.dayOfWeek}';
      _weeklyAvailability[key] = _copyAvailability(availability);
    }

    for (final timeOff in initialTimeOffs) {
      _timeOffs[timeOff.id] = timeOff;
    }
  }

  final Map<String, WeeklyAvailability> _weeklyAvailability = {};
  final Map<String, TimeOff> _timeOffs = {};

  @override
  Future<List<WeeklyAvailability>> getWeeklyAvailability(String tutorId) async {
    final results = _weeklyAvailability.values
        .where((availability) => availability.tutorId == tutorId)
        .map(_copyAvailability)
        .toList();

    return List.unmodifiable(results);
  }

  @override
  Future<void> saveWeeklyAvailability(WeeklyAvailability availability) async {
    WeeklyAvailabilityValidator.validate(availability);

    final key = '${availability.tutorId}_${availability.dayOfWeek}';
    _weeklyAvailability[key] = _copyAvailability(availability);
  }

  @override
  Future<List<TimeOff>> getTimeOffs(String tutorId) async {
    final results = _timeOffs.values
        .where((timeOff) => timeOff.tutorId == tutorId)
        .toList();

    return List.unmodifiable(results);
  }

  @override
  Future<void> saveTimeOff(TimeOff timeOff) async {
    _timeOffs[timeOff.id] = timeOff;
  }

  @override
  Future<void> deleteTimeOff(String timeOffId) async {
    _timeOffs.remove(timeOffId);
  }

  WeeklyAvailability _copyAvailability(WeeklyAvailability availability) {
    return WeeklyAvailability(
      tutorId: availability.tutorId,
      dayOfWeek: availability.dayOfWeek,
      intervals: List<AvailabilityInterval>.unmodifiable(
        availability.intervals,
      ),
      timeZoneId: availability.timeZoneId,
    );
  }
}
