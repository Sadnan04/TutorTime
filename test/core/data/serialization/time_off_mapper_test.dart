import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/time_off_mapper.dart';
import 'package:tutortime/core/domain/time_off.dart';

void main() {
  group('TimeOffMapper', () {
    final timeOff = TimeOff(
      id: 'time-off-1',
      tutorId: 'tutor-1',
      startAt: DateTime.utc(2026, 12, 10, 0),
      endAt: DateTime.utc(2026, 12, 12, 23, 59),
      reason: 'Personal leave',
    );

    test('preserves all fields through a round trip', () {
      final restored = TimeOffMapper.fromMap(TimeOffMapper.toMap(timeOff));

      expect(restored.id, timeOff.id);
      expect(restored.tutorId, timeOff.tutorId);
      expect(restored.startAt, timeOff.startAt);
      expect(restored.endAt, timeOff.endAt);
      expect(restored.reason, timeOff.reason);
    });

    test('serializes and restores timestamps in UTC', () {
      final map = TimeOffMapper.toMap(timeOff);
      final restored = TimeOffMapper.fromMap(map);

      expect(map['startAt'], '2026-12-10T00:00:00.000Z');
      expect(map['endAt'], '2026-12-12T23:59:00.000Z');
      expect(restored.startAt.isUtc, isTrue);
      expect(restored.endAt.isUtc, isTrue);
    });

    test('supports a null reason', () {
      final withoutReason = TimeOff(
        id: 'time-off-2',
        tutorId: 'tutor-1',
        startAt: DateTime.utc(2026, 12, 15),
        endAt: DateTime.utc(2026, 12, 16),
      );

      final restored = TimeOffMapper.fromMap(
        TimeOffMapper.toMap(withoutReason),
      );

      expect(restored.reason, isNull);
    });
  });
}
