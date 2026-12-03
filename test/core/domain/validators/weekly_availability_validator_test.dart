import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/domain/validators/weekly_availability_validator.dart';

void main() {
  group('WeeklyAvailabilityValidator', () {
    WeeklyAvailability createAvailability({
      String tutorId = 'tutor-001',
      int dayOfWeek = DateTime.monday,
      List<AvailabilityInterval> intervals = const [
        AvailabilityInterval(startMinute: 540, endMinute: 660),
        AvailabilityInterval(startMinute: 780, endMinute: 900),
      ],
      String timeZoneId = 'Asia/Dhaka',
    }) {
      return WeeklyAvailability(
        tutorId: tutorId,
        dayOfWeek: dayOfWeek,
        intervals: intervals,
        timeZoneId: timeZoneId,
      );
    }

    test('accepts valid multiple intervals', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(createAvailability()),
        returnsNormally,
      );
    });

    test('rejects an empty tutor ID', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(tutorId: ' '),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an invalid weekday', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(dayOfWeek: 8),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an empty timezone ID', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(timeZoneId: ' '),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an interval with negative start time', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(
            intervals: const [
              AvailabilityInterval(startMinute: -1, endMinute: 60),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an interval ending after midnight', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(
            intervals: const [
              AvailabilityInterval(startMinute: 1380, endMinute: 1441),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an interval with start equal to end', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(
            intervals: const [
              AvailabilityInterval(startMinute: 600, endMinute: 600),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects overlapping intervals', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 720),
              AvailabilityInterval(startMinute: 660, endMinute: 840),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('accepts adjacent intervals', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(
            intervals: const [
              AvailabilityInterval(startMinute: 540, endMinute: 600),
              AvailabilityInterval(startMinute: 600, endMinute: 660),
            ],
          ),
        ),
        returnsNormally,
      );
    });

    test('rejects an unrecognized timezone ID', () {
      expect(
        () => WeeklyAvailabilityValidator.validate(
          createAvailability(timeZoneId: 'Invalid/Timezone'),
        ),
        throwsArgumentError,
      );
    });

    test('accepts recognized IANA timezone IDs', () {
      for (final zone in ['UTC', 'Asia/Dhaka', 'America/New_York']) {
        expect(
          () => WeeklyAvailabilityValidator.validate(
            createAvailability(timeZoneId: zone),
          ),
          returnsNormally,
        );
      }
    });
  });
}
