import '../../domain/time_off.dart';

class TimeOffMapper {
  const TimeOffMapper._();

  static Map<String, dynamic> toMap(TimeOff timeOff) {
    return {
      'id': timeOff.id,
      'tutorId': timeOff.tutorId,
      'startAt': timeOff.startAt.toUtc().toIso8601String(),
      'endAt': timeOff.endAt.toUtc().toIso8601String(),
      'reason': timeOff.reason,
    };
  }

  static TimeOff fromMap(Map<String, dynamic> map) {
    return TimeOff(
      id: map['id'] as String,
      tutorId: map['tutorId'] as String,
      startAt: DateTime.parse(map['startAt'] as String).toUtc(),
      endAt: DateTime.parse(map['endAt'] as String).toUtc(),
      reason: map['reason'] as String?,
    );
  }
}
