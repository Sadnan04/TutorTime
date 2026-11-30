import 'package:flutter/foundation.dart';

@immutable
class TimeOff {
  const TimeOff({
    required this.id,
    required this.tutorId,
    required this.startAt,
    required this.endAt,
    this.reason,
  });

  final String id;
  final String tutorId;
  final DateTime startAt;
  final DateTime endAt;
  final String? reason;
}
