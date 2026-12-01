import '../../domain/booking_event.dart';
import '../../domain/booking_event_type.dart';

class BookingEventMapper {
  const BookingEventMapper._();

  static Map<String, dynamic> toMap(BookingEvent event) {
    return {
      'id': event.id,
      'bookingId': event.bookingId,
      'actorId': event.actorId,
      'eventType': switch (event.eventType) {
        BookingEventType.bookingCreated => 'bookingCreated',
        BookingEventType.bookingCancelled => 'bookingCancelled',
        BookingEventType.bookingRescheduled => 'bookingRescheduled',
        BookingEventType.bookingCompleted => 'bookingCompleted',
        BookingEventType.bookingNoShow => 'bookingNoShow',
      },
      'occurredAt': event.occurredAt.toUtc().toIso8601String(),
      'reason': event.reason,
    };
  }

  static BookingEvent fromMap(Map<String, dynamic> map) {
    final eventTypeValue = map['eventType'];

    final eventType = switch (eventTypeValue) {
      'bookingCreated' => BookingEventType.bookingCreated,
      'bookingCancelled' => BookingEventType.bookingCancelled,
      'bookingRescheduled' => BookingEventType.bookingRescheduled,
      'bookingCompleted' => BookingEventType.bookingCompleted,
      'bookingNoShow' => BookingEventType.bookingNoShow,
      _ => throw FormatException('Unknown booking event type: $eventTypeValue'),
    };

    return BookingEvent(
      id: map['id'] as String,
      bookingId: map['bookingId'] as String,
      actorId: map['actorId'] as String,
      eventType: eventType,
      occurredAt: DateTime.parse(map['occurredAt'] as String).toUtc(),
      reason: map['reason'] as String?,
    );
  }
}
