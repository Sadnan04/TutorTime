import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_availability_repository.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';

void main() {
  group('InMemoryAvailabilityRepository', () {
    late InMemoryAvailabilityRepository repository;

    final availability = WeeklyAvailability(
      tutorId: 'tutor-001',
      dayOfWeek: DateTime.monday,
      intervals: const [AvailabilityInterval(startMinute: 540, endMinute: 720)],
      timeZoneId: 'Asia/Dhaka',
    );

    final timeOff = TimeOff(
      id: 'time-off-001',
      tutorId: 'tutor-001',
      startAt: DateTime.utc(2027, 1, 10),
      endAt: DateTime.utc(2027, 1, 11),
      reason: 'Personal leave',
    );

    setUp(() {
      repository = InMemoryAvailabilityRepository(
        initialWeeklyAvailability: [availability],
        initialTimeOffs: [timeOff],
      );
    });

    test('returns weekly availability for the requested tutor', () async {
      final result = await repository.getWeeklyAvailability('tutor-001');

      expect(result, hasLength(1));
      expect(result.first.dayOfWeek, DateTime.monday);
      expect(result.first.timeZoneId, 'Asia/Dhaka');
    });

    test('does not return another tutor availability', () async {
      final result = await repository.getWeeklyAvailability('tutor-002');

      expect(result, isEmpty);
    });

    test('saves and updates weekly availability', () async {
      final updated = WeeklyAvailability(
        tutorId: 'tutor-001',
        dayOfWeek: DateTime.monday,
        intervals: const [
          AvailabilityInterval(startMinute: 600, endMinute: 780),
        ],
        timeZoneId: 'Asia/Dhaka',
      );

      await repository.saveWeeklyAvailability(updated);

      final result = await repository.getWeeklyAvailability('tutor-001');

      expect(result, hasLength(1));
      expect(result.first.intervals.first.startMinute, 600);
    });

    test('returns an unmodifiable availability list', () async {
      final result = await repository.getWeeklyAvailability('tutor-001');

      expect(() => result.clear(), throwsUnsupportedError);
    });

    test('returns unmodifiable availability intervals', () async {
      final result = await repository.getWeeklyAvailability('tutor-001');

      expect(
        () => result.first.intervals.add(
          const AvailabilityInterval(startMinute: 800, endMinute: 900),
        ),
        throwsUnsupportedError,
      );
    });

    test('returns time-offs for the requested tutor', () async {
      final result = await repository.getTimeOffs('tutor-001');

      expect(result, hasLength(1));
      expect(result.first.id, 'time-off-001');
    });

    test('saves and deletes time-off records', () async {
      final anotherTimeOff = TimeOff(
        id: 'time-off-002',
        tutorId: 'tutor-001',
        startAt: DateTime.utc(2027, 2, 1),
        endAt: DateTime.utc(2027, 2, 2),
        reason: 'Unavailable',
      );

      await repository.saveTimeOff(anotherTimeOff);

      expect(await repository.getTimeOffs('tutor-001'), hasLength(2));

      await repository.deleteTimeOff('time-off-002');

      final result = await repository.getTimeOffs('tutor-001');

      expect(result, hasLength(1));
      expect(result.first.id, 'time-off-001');
    });

    test('returns an unmodifiable time-off list', () async {
      final result = await repository.getTimeOffs('tutor-001');

      expect(() => result.clear(), throwsUnsupportedError);
    });
  });
}
