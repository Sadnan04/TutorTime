import '../time_off.dart';
import '../weekly_availability.dart';

abstract interface class AvailabilityRepository {
  Future<List<WeeklyAvailability>> getWeeklyAvailability(String tutorId);

  Future<void> saveWeeklyAvailability(WeeklyAvailability availability);

  Future<List<TimeOff>> getTimeOffs(String tutorId);

  Future<void> saveTimeOff(TimeOff timeOff);

  Future<void> deleteTimeOff(String timeOffId);
}
