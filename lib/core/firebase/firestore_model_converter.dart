import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/serialization/app_user_mapper.dart';
import '../data/serialization/booking_event_mapper.dart';
import '../data/serialization/booking_mapper.dart';
import '../data/serialization/student_profile_mapper.dart';
import '../data/serialization/time_off_mapper.dart';
import '../data/serialization/tutor_profile_mapper.dart';
import '../data/serialization/weekly_availability_mapper.dart';
import '../domain/app_user.dart';
import '../domain/booking.dart';
import '../domain/booking_event.dart';
import '../domain/student_profile.dart';
import '../domain/time_off.dart';
import '../domain/tutor_profile.dart';
import '../domain/weekly_availability.dart';

/// Converts domain models to and from Firestore document maps.
///
/// Reuses the core serialization mappers while handling Firestore [Timestamp]
/// values, document ID fallbacks, optional fields, and strict [FormatException]
/// reporting for missing or malformed required fields.
class FirestoreModelConverter {
  const FirestoreModelConverter._();

  static Map<String, dynamic> appUserToFirestore(
    AppUser user, {
    bool includeCreatedAt = false,
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    return {
      ...AppUserMapper.toMap(user),
      if (includeCreatedAt) 'createdAt': timestamp,
      'updatedAt': timestamp,
    };
  }

  static AppUser appUserFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final id = _requireNonEmptyString(data, 'id', fallback: documentId);
    final name = _optionalDisplayName(data, 'name');
    final email = _optionalString(data, 'email');
    final role = _requireNonEmptyString(data, 'role');

    return AppUserMapper.fromMap({
      'id': id,
      'name': name,
      'email': email,
      'role': role,
    });
  }

  static Map<String, dynamic> studentProfileToFirestore(
    StudentProfile profile, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    return {...StudentProfileMapper.toMap(profile), 'updatedAt': timestamp};
  }

  static StudentProfile studentProfileFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final userId = _requireNonEmptyString(data, 'userId', fallback: documentId);
    final educationLevel = _optionalString(data, 'educationLevel');
    final learningGoals = _stringList(data, 'learningGoals');

    return StudentProfileMapper.fromMap({
      'userId': userId,
      'educationLevel': educationLevel,
      'learningGoals': learningGoals,
    });
  }

  static Map<String, dynamic> tutorProfileToFirestore(
    TutorProfile profile, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    return {...TutorProfileMapper.toMap(profile), 'updatedAt': timestamp};
  }

  static TutorProfile tutorProfileFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final userId = _requireNonEmptyString(data, 'userId', fallback: documentId);
    final subjects = _stringList(data, 'subjects');
    final biography = _optionalString(data, 'biography');
    final sessionMinutes = _requireInt(data, 'sessionMinutes');
    if (sessionMinutes <= 0) {
      throw FormatException('Invalid tutor sessionMinutes: $sessionMinutes');
    }
    final hourlyRate = _requireDouble(data, 'hourlyRate');
    if (hourlyRate < 0) {
      throw FormatException('Invalid tutor hourlyRate: $hourlyRate');
    }
    final currency = _requireNonEmptyString(data, 'currency');

    return TutorProfileMapper.fromMap({
      'userId': userId,
      'subjects': subjects,
      'biography': biography,
      'sessionMinutes': sessionMinutes,
      'hourlyRate': hourlyRate,
      'currency': currency,
    });
  }

  static Map<String, dynamic> weeklyAvailabilityToFirestore(
    WeeklyAvailability availability, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    return {
      ...WeeklyAvailabilityMapper.toMap(availability),
      'updatedAt': timestamp,
    };
  }

  static WeeklyAvailability weeklyAvailabilityFromFirestore(
    Map<String, dynamic> data,
  ) {
    final tutorId = _requireNonEmptyString(data, 'tutorId');
    final dayOfWeek = _requireInt(data, 'dayOfWeek');
    if (dayOfWeek < DateTime.monday || dayOfWeek > DateTime.sunday) {
      throw FormatException('Invalid dayOfWeek: $dayOfWeek');
    }
    final timeZoneId = _requireNonEmptyString(data, 'timeZoneId');
    final intervals = _availabilityIntervals(data, 'intervals');

    return WeeklyAvailabilityMapper.fromMap({
      'tutorId': tutorId,
      'dayOfWeek': dayOfWeek,
      'timeZoneId': timeZoneId,
      'intervals': intervals,
    });
  }

  static Map<String, dynamic> timeOffToFirestore(
    TimeOff timeOff, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    final map = TimeOffMapper.toMap(timeOff);
    map['startAt'] = Timestamp.fromDate(timeOff.startAt.toUtc());
    map['endAt'] = Timestamp.fromDate(timeOff.endAt.toUtc());
    map['updatedAt'] = timestamp;
    return map;
  }

  static TimeOff timeOffFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final id = _requireNonEmptyString(data, 'id', fallback: documentId);
    final tutorId = _requireNonEmptyString(data, 'tutorId');
    final startAt = _requireUtcIsoString(data, 'startAt');
    final endAt = _requireUtcIsoString(data, 'endAt');
    final reason = _nullableString(data, 'reason');

    return TimeOffMapper.fromMap({
      'id': id,
      'tutorId': tutorId,
      'startAt': startAt,
      'endAt': endAt,
      'reason': reason,
    });
  }

  static Map<String, dynamic> bookingToFirestore(
    Booking booking, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    final map = BookingMapper.toMap(booking);
    map['startAt'] = Timestamp.fromDate(booking.startAt.toUtc());
    map['endAt'] = Timestamp.fromDate(booking.endAt.toUtc());
    map['updatedAt'] = timestamp;
    return map;
  }

  static Booking bookingFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final id = _requireNonEmptyString(data, 'id', fallback: documentId);
    final studentId = _requireNonEmptyString(data, 'studentId');
    final tutorId = _requireNonEmptyString(data, 'tutorId');
    final subject = _requireNonEmptyString(data, 'subject');
    final startAt = _requireUtcIsoString(data, 'startAt');
    final endAt = _requireUtcIsoString(data, 'endAt');
    final sessionMinutes = _requireInt(data, 'sessionMinutes');
    if (sessionMinutes <= 0) {
      throw FormatException('Invalid booking sessionMinutes: $sessionMinutes');
    }
    final tutorNameSnapshot = _optionalDisplayName(data, 'tutorNameSnapshot');
    final hourlyRateSnapshot = _requireDouble(data, 'hourlyRateSnapshot');
    if (hourlyRateSnapshot < 0) {
      throw FormatException(
        'Invalid booking hourlyRateSnapshot: $hourlyRateSnapshot',
      );
    }
    final currencySnapshot = _requireNonEmptyString(data, 'currencySnapshot');
    final status = _requireNonEmptyString(data, 'status');
    final note = _nullableString(data, 'note');

    return BookingMapper.fromMap({
      'id': id,
      'studentId': studentId,
      'tutorId': tutorId,
      'subject': subject,
      'startAt': startAt,
      'endAt': endAt,
      'sessionMinutes': sessionMinutes,
      'tutorNameSnapshot': tutorNameSnapshot,
      'hourlyRateSnapshot': hourlyRateSnapshot,
      'currencySnapshot': currencySnapshot,
      'status': status,
      'note': note,
    });
  }

  static Map<String, dynamic> bookingEventToFirestore(
    BookingEvent event, {
    FieldValue? serverTimestamp,
  }) {
    final timestamp = serverTimestamp ?? FieldValue.serverTimestamp();
    final map = BookingEventMapper.toMap(event);
    map['occurredAt'] = timestamp;
    return map;
  }

  static BookingEvent bookingEventFromFirestore(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final id = _requireNonEmptyString(data, 'id', fallback: documentId);
    final bookingId = _requireNonEmptyString(data, 'bookingId');
    final actorId = _requireNonEmptyString(data, 'actorId');
    final eventType = _requireNonEmptyString(data, 'eventType');
    final occurredAt = _requireUtcIsoString(data, 'occurredAt');
    final reason = _nullableString(data, 'reason');

    return BookingEventMapper.fromMap({
      'id': id,
      'bookingId': bookingId,
      'actorId': actorId,
      'eventType': eventType,
      'occurredAt': occurredAt,
      'reason': reason,
    });
  }

  static String _requireNonEmptyString(
    Map<String, dynamic> map,
    String key, {
    String? fallback,
  }) {
    final value = map[key];
    if (value == null) {
      if (fallback != null && fallback.trim().isNotEmpty) {
        return fallback.trim();
      }
      throw FormatException('Missing required field: $key');
    }
    if (value is! String) {
      throw FormatException('Expected string for field: $key');
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      if (fallback != null && fallback.trim().isNotEmpty) {
        return fallback.trim();
      }
      throw FormatException('Field cannot be empty: $key');
    }
    return trimmed;
  }

  static String _optionalString(
    Map<String, dynamic> map,
    String key, {
    String defaultValue = '',
  }) {
    if (!map.containsKey(key) || map[key] == null) {
      return defaultValue;
    }
    final value = map[key];
    if (value is! String) {
      throw FormatException('Expected string for field: $key');
    }
    return value;
  }

  static String _optionalDisplayName(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      return 'Unknown user';
    }
    final value = map[key];
    if (value is! String) {
      throw FormatException('Expected string for field: $key');
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? 'Unknown user' : trimmed;
  }

  static String? _nullableString(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      return null;
    }
    final value = map[key];
    if (value is! String) {
      throw FormatException('Expected string for optional field: $key');
    }
    return value;
  }

  static List<String> _stringList(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      return const <String>[];
    }
    final raw = map[key];
    if (raw is! List) {
      throw FormatException('Expected list for field: $key');
    }
    final result = <String>[];
    for (final item in raw) {
      if (item is! String) {
        throw FormatException('Expected string element in list field: $key');
      }
      result.add(item);
    }
    return result;
  }

  static List<Map<String, dynamic>> _availabilityIntervals(
    Map<String, dynamic> map,
    String key,
  ) {
    if (!map.containsKey(key) || map[key] == null) {
      return const <Map<String, dynamic>>[];
    }
    final raw = map[key];
    if (raw is! List) {
      throw FormatException('Expected list for field: $key');
    }
    final intervals = <Map<String, dynamic>>[];
    for (final element in raw) {
      if (element is! Map) {
        throw FormatException('Expected map element in intervals list.');
      }
      final intervalMap = Map<String, dynamic>.from(element);
      final startMinute = _requireInt(intervalMap, 'startMinute');
      final endMinute = _requireInt(intervalMap, 'endMinute');
      intervals.add({'startMinute': startMinute, 'endMinute': endMinute});
    }
    return intervals;
  }

  static int _requireInt(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      throw FormatException('Missing required integer field: $key');
    }
    final value = map[key];
    if (value is int) {
      return value;
    }
    if (value is num && value.isFinite && value % 1 == 0) {
      return value.toInt();
    }
    throw FormatException('Expected integer for field: $key');
  }

  static double _requireDouble(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      throw FormatException('Missing required numeric field: $key');
    }
    final value = map[key];
    if (value is num && value.isFinite) {
      return value.toDouble();
    }
    throw FormatException('Expected finite number for field: $key');
  }

  static String _requireUtcIsoString(Map<String, dynamic> map, String key) {
    if (!map.containsKey(key) || map[key] == null) {
      throw FormatException('Missing required timestamp field: $key');
    }
    final value = map[key];
    if (value is Timestamp) {
      return value.toDate().toUtc().toIso8601String();
    }
    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed == null) {
        throw FormatException('Invalid timestamp string for field: $key');
      }
      return parsed.toUtc().toIso8601String();
    }
    throw FormatException('Expected timestamp for field: $key');
  }
}
