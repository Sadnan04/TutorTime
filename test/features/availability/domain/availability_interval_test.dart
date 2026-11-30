import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/features/availability/domain/availability_interval.dart';

void main() {
  group('AvailabilityInterval', () {
    test('accepts a valid interval', () {
      const interval = AvailabilityInterval(
        startMinutes: 9 * 60,
        endMinutes: 10 * 60,
      );

      expect(interval.isValid, isTrue);
    });

    test('rejects an interval ending at its start time', () {
      const interval = AvailabilityInterval(
        startMinutes: 10 * 60,
        endMinutes: 10 * 60,
      );

      expect(interval.isValid, isFalse);
    });

    test('rejects an interval ending before its start time', () {
      const interval = AvailabilityInterval(
        startMinutes: 11 * 60,
        endMinutes: 10 * 60,
      );

      expect(interval.isValid, isFalse);
    });

    test('rejects an interval ending after midnight', () {
      const interval = AvailabilityInterval(
        startMinutes: 23 * 60,
        endMinutes: 25 * 60,
      );

      expect(interval.isValid, isFalse);
    });

    test('detects overlapping intervals', () {
      const first = AvailabilityInterval(
        startMinutes: 9 * 60,
        endMinutes: 11 * 60,
      );
      const second = AvailabilityInterval(
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      );

      expect(first.overlaps(second), isTrue);
    });

    test('allows adjacent intervals without overlap', () {
      const first = AvailabilityInterval(
        startMinutes: 9 * 60,
        endMinutes: 10 * 60,
      );
      const second = AvailabilityInterval(
        startMinutes: 10 * 60,
        endMinutes: 11 * 60,
      );

      expect(first.overlaps(second), isFalse);
    });
  });
}
