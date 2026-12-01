import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/booking_event_mapper.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';

void main() {
  group('BookingEventMapper', () {
    final event = BookingEvent(
      id: 'event-1',
      bookingId: 'booking-1',
      actorId: 'student-1',
      eventType: BookingEventType.bookingCreated,
      occurredAt: DateTime.utc(2026, 12, 1, 10),
      reason: 'New booking',
    );

    test('preserves event data through a round trip', () {
      final restored = BookingEventMapper.fromMap(
        BookingEventMapper.toMap(event),
      );

      expect(restored.id, event.id);
      expect(restored.bookingId, event.bookingId);
      expect(restored.actorId, event.actorId);
      expect(restored.eventType, event.eventType);
      expect(restored.occurredAt, event.occurredAt);
      expect(restored.reason, event.reason);
    });

    test('serializes event timestamp as UTC', () {
      final map = BookingEventMapper.toMap(event);

      expect(map['occurredAt'], '2026-12-01T10:00:00.000Z');
    });

    test('restores timestamp as UTC', () {
      final restored = BookingEventMapper.fromMap(
        BookingEventMapper.toMap(event),
      );

      expect(restored.occurredAt.isUtc, isTrue);
    });

    test('supports null reason', () {
      final eventWithoutReason = BookingEvent(
        id: 'event-2',
        bookingId: 'booking-1',
        actorId: 'tutor-1',
        eventType: BookingEventType.bookingCompleted,
        occurredAt: DateTime.utc(2026, 12, 1, 11),
      );

      final restored = BookingEventMapper.fromMap(
        BookingEventMapper.toMap(eventWithoutReason),
      );

      expect(restored.reason, isNull);
    });

    test('rejects unknown event type', () {
      final map = BookingEventMapper.toMap(event);
      map['eventType'] = 'unknown';

      expect(() => BookingEventMapper.fromMap(map), throwsFormatException);
    });
  });
}
