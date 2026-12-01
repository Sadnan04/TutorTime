import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/weekly_availability_mapper.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';

void main() {
  group('WeeklyAvailabilityMapper', () {
    final availability = WeeklyAvailability(
      tutorId: 'tutor-1',
      dayOfWeek: 6,
      timeZoneId: 'Asia/Dhaka',
      intervals: const [
        AvailabilityInterval(startMinute: 540, endMinute: 720),
        AvailabilityInterval(startMinute: 840, endMinute: 1020),
      ],
    );

    test('preserves tutor ID, weekday and timezone', () {
      final restored = WeeklyAvailabilityMapper.fromMap(
        WeeklyAvailabilityMapper.toMap(availability),
      );

      expect(restored.tutorId, 'tutor-1');
      expect(restored.dayOfWeek, 6);
      expect(restored.timeZoneId, 'Asia/Dhaka');
    });

    test('preserves all availability intervals', () {
      final restored = WeeklyAvailabilityMapper.fromMap(
        WeeklyAvailabilityMapper.toMap(availability),
      );

      expect(restored.intervals, hasLength(2));
      expect(restored.intervals[0].startMinute, 540);
      expect(restored.intervals[0].endMinute, 720);
      expect(restored.intervals[1].startMinute, 840);
      expect(restored.intervals[1].endMinute, 1020);
    });

    test('serializes intervals as map entries', () {
      final map = WeeklyAvailabilityMapper.toMap(availability);

      expect(map['intervals'], [
        {'startMinute': 540, 'endMinute': 720},
        {'startMinute': 840, 'endMinute': 1020},
      ]);
    });

    test('restores intervals as an unmodifiable list', () {
      final restored = WeeklyAvailabilityMapper.fromMap(
        WeeklyAvailabilityMapper.toMap(availability),
      );

      expect(
        () => restored.intervals.add(
          const AvailabilityInterval(startMinute: 1080, endMinute: 1200),
        ),
        throwsUnsupportedError,
      );
    });

    test('preserves data through a complete round trip', () {
      final restored = WeeklyAvailabilityMapper.fromMap(
        WeeklyAvailabilityMapper.toMap(availability),
      );

      expect(
        WeeklyAvailabilityMapper.toMap(restored),
        WeeklyAvailabilityMapper.toMap(availability),
      );
    });
  });
}
