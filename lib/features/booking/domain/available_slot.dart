import 'package:flutter/foundation.dart';

@immutable
class AvailableSlot {
  const AvailableSlot({
    required this.id,
    required this.tutorId,
    required this.startsAt,
    required this.endsAt,
    required this.timeZoneId,
  });

  final String id;
  final String tutorId;
  final DateTime startsAt;
  final DateTime endsAt;
  final String timeZoneId;

  Duration get duration => endsAt.difference(startsAt);

  DateTime get startsAtUtc => startsAt.toUtc();
  DateTime get endsAtUtc => endsAt.toUtc();
}
