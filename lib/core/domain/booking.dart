import 'package:flutter/foundation.dart';

import 'booking_status.dart';

@immutable
class Booking {
  const Booking({
    required this.id,
    required this.studentId,
    required this.tutorId,
    required this.subject,
    required this.startAt,
    required this.endAt,
    required this.sessionMinutes,
    required this.tutorNameSnapshot,
    required this.hourlyRateSnapshot,
    required this.currencySnapshot,
    required this.status,
    this.note,
  });

  final String id;
  final String studentId;
  final String tutorId;
  final String subject;
  final DateTime startAt;
  final DateTime endAt;
  final int sessionMinutes;
  final String tutorNameSnapshot;
  final double hourlyRateSnapshot;
  final String currencySnapshot;
  final BookingStatus status;
  final String? note;

  Booking copyWith({BookingStatus? status, String? note}) {
    return Booking(
      id: id,
      studentId: studentId,
      tutorId: tutorId,
      subject: subject,
      startAt: startAt,
      endAt: endAt,
      sessionMinutes: sessionMinutes,
      tutorNameSnapshot: tutorNameSnapshot,
      hourlyRateSnapshot: hourlyRateSnapshot,
      currencySnapshot: currencySnapshot,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }
}
