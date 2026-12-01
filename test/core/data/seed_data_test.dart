import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/seed_data.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/user_role.dart';

void main() {
  group('SeedData', () {
    test('provides representative users and profiles', () {
      expect(SeedData.users, hasLength(4));
      expect(
        SeedData.users.where((user) => user.role == UserRole.student),
        hasLength(2),
      );
      expect(
        SeedData.users.where((user) => user.role == UserRole.tutor),
        hasLength(2),
      );
      expect(SeedData.studentProfiles, hasLength(2));
      expect(SeedData.tutorProfiles, hasLength(2));
    });

    test('provides weekly availability and time-off records', () {
      expect(SeedData.weeklyAvailability, hasLength(4));
      expect(SeedData.timeOffs, hasLength(2));

      for (final availability in SeedData.weeklyAvailability) {
        expect(availability.timeZoneId, 'Asia/Dhaka');
        expect(availability.intervals, isNotEmpty);
      }
    });

    test('provides bookings with representative statuses', () {
      expect(SeedData.bookings, hasLength(3));
      expect(
        SeedData.bookings.map((booking) => booking.status),
        containsAll([
          BookingStatus.upcoming,
          BookingStatus.completed,
          BookingStatus.cancelled,
        ]),
      );
    });

    test('stores booking timestamps as UTC', () {
      for (final booking in SeedData.bookings) {
        expect(booking.startAt.isUtc, isTrue);
        expect(booking.endAt.isUtc, isTrue);
      }

      for (final event in SeedData.bookingEvents) {
        expect(event.occurredAt.isUtc, isTrue);
      }
    });

    test('booking snapshots preserve historical tutor details', () {
      final booking = SeedData.bookings.first;

      expect(booking.tutorNameSnapshot, 'Nusrat Jahan');
      expect(booking.hourlyRateSnapshot, 800);
      expect(booking.currencySnapshot, 'BDT');
    });

    test('provides booking events for seeded bookings', () {
      expect(SeedData.bookingEvents, hasLength(3));

      for (final event in SeedData.bookingEvents) {
        expect(
          SeedData.bookings.any((booking) => booking.id == event.bookingId),
          isTrue,
        );
      }
    });

    test('seed collections cannot be modified', () {
      expect(() => SeedData.users.clear(), throwsUnsupportedError);

      expect(() => SeedData.tutorProfiles.clear(), throwsUnsupportedError);
    });
  });
}
