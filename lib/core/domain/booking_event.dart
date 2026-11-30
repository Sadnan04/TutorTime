import 'package:flutter/foundation.dart';

import 'booking_event_type.dart';

@immutable
class BookingEvent {
  const BookingEvent({
    required this.id,
    required this.bookingId,
    required this.actorId,
    required this.eventType,
    required this.occurredAt,
    this.reason,
  });

  final String id;
  final String bookingId;
  final String actorId;
  final BookingEventType eventType;
  final DateTime occurredAt;
  final String? reason;
}
