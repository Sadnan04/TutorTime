import '../domain/booking_slot.dart';

/// Returns demonstration slots for a date.
///
/// These slots are local sample data, not verified tutor availability.
List<BookingSlot> getMockBookingSlots(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);

  final hours = switch (day.weekday) {
    DateTime.saturday => [10, 13],
    DateTime.sunday => <int>[],
    _ => [10, 14, 17],
  };

  return hours.map((hour) {
    final startsAt = DateTime(day.year, day.month, day.day, hour);

    return BookingSlot(
      id: '${day.year}-${day.month}-${day.day}-$hour',
      startsAt: startsAt,
    );
  }).toList();
}
