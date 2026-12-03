import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/domain/booking.dart';
import '../../../core/domain/booking_status.dart';
import '../../../core/domain/time_off.dart';
import '../../../core/domain/weekly_availability.dart';
import '../domain/available_slot.dart';

class SlotGenerationService {
  SlotGenerationService() {
    timezone_data.initializeTimeZones();
  }

  List<AvailableSlot> generateSlots({
    required String tutorId,
    required List<WeeklyAvailability> weeklyAvailability,
    required List<TimeOff> timeOffs,
    required int sessionMinutes,
    required DateTime now,
    int days = 14,
    List<Booking> activeBookings = const [],
  }) {
    if (sessionMinutes != 30 && sessionMinutes != 60) {
      throw ArgumentError('Session duration must be 30 or 60 minutes.');
    }

    if (days < 1) {
      throw ArgumentError('Days must be at least 1.');
    }

    final schedules = weeklyAvailability
        .where((schedule) => schedule.tutorId == tutorId)
        .toList();

    if (schedules.isEmpty) return const [];

    final timeZoneId = schedules.first.timeZoneId;
    if (schedules.any((schedule) => schedule.timeZoneId != timeZoneId)) {
      throw ArgumentError('A tutor must use one consistent timezone.');
    }

    final location = timeZoneId == 'UTC' ? tz.UTC : tz.getLocation(timeZoneId);
    final localNow = tz.TZDateTime.from(now.toUtc(), location);
    final firstDate = DateTime(localNow.year, localNow.month, localNow.day);
    final cutoffUtc = now.toUtc().add(const Duration(hours: 1));

    final tutorTimeOffs = timeOffs
        .where((timeOff) => timeOff.tutorId == tutorId)
        .toList();
    final tutorActiveBookings = activeBookings
        .where(
          (booking) =>
              booking.tutorId == tutorId &&
              booking.status == BookingStatus.upcoming,
        )
        .toList();

    final slots = <AvailableSlot>[];

    for (var dayOffset = 0; dayOffset < days; dayOffset++) {
      final date = DateTime(
        firstDate.year,
        firstDate.month,
        firstDate.day + dayOffset,
      );

      final daySchedules = schedules.where(
        (schedule) => schedule.dayOfWeek == date.weekday,
      );

      for (final schedule in daySchedules) {
        for (final interval in schedule.intervals) {
          final lastStart = interval.endMinute - sessionMinutes;

          for (
            var startMinute = interval.startMinute;
            startMinute <= lastStart;
            startMinute += sessionMinutes
          ) {
            final startDayOffset = startMinute ~/ (24 * 60);
            final normalizedStartDate = DateTime(
              date.year,
              date.month,
              date.day + startDayOffset,
            );
            final startRemainderTotal = startMinute % (24 * 60);
            final startHour = startRemainderTotal ~/ 60;
            final startRemainder = startRemainderTotal % 60;

            final localStart = tz.TZDateTime(
              location,
              normalizedStartDate.year,
              normalizedStartDate.month,
              normalizedStartDate.day,
              startHour,
              startRemainder,
            );

            // Skip local times that do not exist because of a DST jump.
            if (localStart.year != normalizedStartDate.year ||
                localStart.month != normalizedStartDate.month ||
                localStart.day != normalizedStartDate.day ||
                localStart.hour != startHour ||
                localStart.minute != startRemainder) {
              continue;
            }

            final startUtc = localStart.toUtc();
            final endUtc = startUtc.add(Duration(minutes: sessionMinutes));

            if (startUtc.isBefore(cutoffUtc)) continue;

            final intervalEndMinute = interval.endMinute;
            final endDate = DateTime(
              date.year,
              date.month,
              date.day + intervalEndMinute ~/ (24 * 60),
            );
            final endRemainder = intervalEndMinute % (24 * 60);
            final localIntervalEnd = tz.TZDateTime(
              location,
              endDate.year,
              endDate.month,
              endDate.day,
              endRemainder ~/ 60,
              endRemainder % 60,
            );

            if (endUtc.isAfter(localIntervalEnd.toUtc())) continue;

            final overlapsTimeOff = tutorTimeOffs.any((timeOff) {
              final timeOffStart = timeOff.startAt.toUtc();
              final timeOffEnd = timeOff.endAt.toUtc();

              return startUtc.isBefore(timeOffEnd) &&
                  endUtc.isAfter(timeOffStart);
            });

            if (overlapsTimeOff) continue;

            final overlapsActiveBooking = tutorActiveBookings.any((booking) {
              final bookingStart = booking.startAt.toUtc();
              final bookingEnd = booking.endAt.toUtc();

              return startUtc.isBefore(bookingEnd) &&
                  endUtc.isAfter(bookingStart);
            });

            if (overlapsActiveBooking) continue;

            slots.add(
              AvailableSlot(
                id: '${tutorId}_${startUtc.microsecondsSinceEpoch}',
                tutorId: tutorId,
                startsAt: startUtc,
                endsAt: endUtc,
                timeZoneId: timeZoneId,
              ),
            );
          }
        }
      }
    }

    slots.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return List.unmodifiable(slots);
  }
}
