import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/student_profile.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/firebase/firestore_model_converter.dart';

void main() {
  group('FirestoreModelConverter', () {
    group('AppUser', () {
      test('serializes and restores AppUser with documentId fallback', () {
        const user = AppUser(
          id: 'user-1',
          name: 'Ayesha Rahman',
          email: 'ayesha@example.com',
          role: UserRole.student,
        );

        final firestoreMap = FirestoreModelConverter.appUserToFirestore(
          user,
          includeCreatedAt: true,
        );
        expect(firestoreMap['id'], 'user-1');
        expect(firestoreMap['name'], 'Ayesha Rahman');
        expect(firestoreMap['email'], 'ayesha@example.com');
        expect(firestoreMap['role'], 'student');
        expect(firestoreMap.containsKey('password'), isFalse);
        expect(firestoreMap['createdAt'], isA<FieldValue>());
        expect(firestoreMap['updatedAt'], isA<FieldValue>());

        final withoutId = Map<String, dynamic>.from(firestoreMap)..remove('id');
        final restored = FirestoreModelConverter.appUserFromFirestore(
          withoutId,
          documentId: 'user-1',
        );

        expect(restored.id, 'user-1');
        expect(restored.name, 'Ayesha Rahman');
        expect(restored.email, 'ayesha@example.com');
        expect(restored.role, UserRole.student);
      });

      test('handles missing optional name and email safely', () {
        final restored = FirestoreModelConverter.appUserFromFirestore({
          'role': 'tutor',
        }, documentId: 'tutor-1');

        expect(restored.id, 'tutor-1');
        expect(restored.name, 'Unknown user');
        expect(restored.email, '');
        expect(restored.role, UserRole.tutor);
      });

      test('throws FormatException for malformed or missing role', () {
        expect(
          () => FirestoreModelConverter.appUserFromFirestore({
            'id': 'user-1',
            'role': 'admin',
          }),
          throwsFormatException,
        );
        expect(
          () => FirestoreModelConverter.appUserFromFirestore({
            'id': 'user-1',
            'name': 123,
            'role': 'student',
          }),
          throwsFormatException,
        );
      });
    });

    group('StudentProfile', () {
      test('round-trips and defaults missing optional profile fields', () {
        final profile = StudentProfile(
          userId: 'student-1',
          educationLevel: 'Undergraduate',
          learningGoals: List.unmodifiable(['Flutter', 'Dart']),
        );

        final firestoreMap = FirestoreModelConverter.studentProfileToFirestore(
          profile,
        );
        final restored = FirestoreModelConverter.studentProfileFromFirestore(
          firestoreMap,
        );

        expect(restored.userId, 'student-1');
        expect(restored.educationLevel, 'Undergraduate');
        expect(restored.learningGoals, ['Flutter', 'Dart']);
        expect(
          () => restored.learningGoals.add('Extra'),
          throwsUnsupportedError,
        );

        final minimal = FirestoreModelConverter.studentProfileFromFirestore(
          const <String, dynamic>{},
          documentId: 'student-2',
        );
        expect(minimal.userId, 'student-2');
        expect(minimal.educationLevel, '');
        expect(minimal.learningGoals, isEmpty);
      });

      test('throws FormatException for malformed learningGoals', () {
        expect(
          () => FirestoreModelConverter.studentProfileFromFirestore({
            'userId': 'student-1',
            'learningGoals': 'not-a-list',
          }),
          throwsFormatException,
        );
        expect(
          () => FirestoreModelConverter.studentProfileFromFirestore({
            'userId': 'student-1',
            'learningGoals': ['Flutter', 42],
          }),
          throwsFormatException,
        );
      });
    });

    group('TutorProfile', () {
      test('round-trips and defaults missing optional subjects/biography', () {
        final profile = TutorProfile(
          userId: 'tutor-1',
          subjects: List.unmodifiable(['Mathematics', 'Physics']),
          biography: 'Experienced tutor.',
          sessionMinutes: 60,
          hourlyRate: 800,
          currency: 'BDT',
        );

        final firestoreMap = FirestoreModelConverter.tutorProfileToFirestore(
          profile,
        );
        final restored = FirestoreModelConverter.tutorProfileFromFirestore(
          firestoreMap,
        );

        expect(restored.userId, 'tutor-1');
        expect(restored.subjects, ['Mathematics', 'Physics']);
        expect(restored.biography, 'Experienced tutor.');
        expect(restored.sessionMinutes, 60);
        expect(restored.hourlyRate, 800.0);
        expect(restored.currency, 'BDT');
        expect(
          () => restored.subjects.add('Chemistry'),
          throwsUnsupportedError,
        );

        final minimal = FirestoreModelConverter.tutorProfileFromFirestore({
          'sessionMinutes': 30.0,
          'hourlyRate': 500,
          'currency': 'BDT',
        }, documentId: 'tutor-2');
        expect(minimal.userId, 'tutor-2');
        expect(minimal.subjects, isEmpty);
        expect(minimal.biography, '');
        expect(minimal.sessionMinutes, 30);
      });

      test('throws FormatException for malformed tutor fields', () {
        expect(
          () => FirestoreModelConverter.tutorProfileFromFirestore({
            'userId': 'tutor-1',
            'sessionMinutes': '60',
            'hourlyRate': 500,
            'currency': 'BDT',
          }),
          throwsFormatException,
        );
        expect(
          () => FirestoreModelConverter.tutorProfileFromFirestore({
            'userId': 'tutor-1',
            'sessionMinutes': 0,
            'hourlyRate': 500,
            'currency': 'BDT',
          }),
          throwsFormatException,
        );
        expect(
          () => FirestoreModelConverter.tutorProfileFromFirestore({
            'userId': 'tutor-1',
            'sessionMinutes': 60,
            'hourlyRate': -10,
            'currency': 'BDT',
          }),
          throwsFormatException,
        );
      });
    });

    group('WeeklyAvailability', () {
      test('round-trips intervals and handles omitted intervals list', () {
        final availability = WeeklyAvailability(
          tutorId: 'tutor-1',
          dayOfWeek: DateTime.monday,
          intervals: List.unmodifiable([
            const AvailabilityInterval(startMinute: 540, endMinute: 720),
          ]),
          timeZoneId: 'Asia/Dhaka',
        );

        final firestoreMap =
            FirestoreModelConverter.weeklyAvailabilityToFirestore(availability);
        final restored =
            FirestoreModelConverter.weeklyAvailabilityFromFirestore(
              firestoreMap,
            );

        expect(restored.tutorId, 'tutor-1');
        expect(restored.dayOfWeek, DateTime.monday);
        expect(restored.timeZoneId, 'Asia/Dhaka');
        expect(restored.intervals, hasLength(1));
        expect(restored.intervals.first.startMinute, 540);
        expect(
          () => restored.intervals.add(
            const AvailabilityInterval(startMinute: 800, endMinute: 900),
          ),
          throwsUnsupportedError,
        );

        final emptyIntervals =
            FirestoreModelConverter.weeklyAvailabilityFromFirestore({
              'tutorId': 'tutor-1',
              'dayOfWeek': DateTime.tuesday,
              'timeZoneId': 'Asia/Dhaka',
            });
        expect(emptyIntervals.intervals, isEmpty);
      });

      test(
        'throws FormatException for out-of-range dayOfWeek or bad interval',
        () {
          expect(
            () => FirestoreModelConverter.weeklyAvailabilityFromFirestore({
              'tutorId': 'tutor-1',
              'dayOfWeek': 8,
              'timeZoneId': 'Asia/Dhaka',
            }),
            throwsFormatException,
          );
          expect(
            () => FirestoreModelConverter.weeklyAvailabilityFromFirestore({
              'tutorId': 'tutor-1',
              'dayOfWeek': 1,
              'timeZoneId': 'Asia/Dhaka',
              'intervals': ['bad'],
            }),
            throwsFormatException,
          );
        },
      );
    });

    group('TimeOff', () {
      test('serializes Firestore Timestamps and supports optional reason', () {
        final timeOff = TimeOff(
          id: 'to-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2027, 1, 10, 0),
          endAt: DateTime.utc(2027, 1, 11, 0),
        );

        final firestoreMap = FirestoreModelConverter.timeOffToFirestore(
          timeOff,
        );
        expect(firestoreMap['startAt'], isA<Timestamp>());
        expect(firestoreMap['endAt'], isA<Timestamp>());

        final restored = FirestoreModelConverter.timeOffFromFirestore(
          firestoreMap,
        );
        expect(restored.id, 'to-1');
        expect(restored.startAt.isUtc, isTrue);
        expect(restored.startAt, timeOff.startAt);
        expect(restored.endAt, timeOff.endAt);
        expect(restored.reason, isNull);
      });

      test('parses ISO-8601 strings and rejects malformed timestamps', () {
        final restored = FirestoreModelConverter.timeOffFromFirestore({
          'tutorId': 'tutor-1',
          'startAt': '2027-01-10T00:00:00.000Z',
          'endAt': DateTime.utc(2027, 1, 11),
          'reason': 'Leave',
        }, documentId: 'to-2');

        expect(restored.id, 'to-2');
        expect(restored.reason, 'Leave');

        expect(
          () => FirestoreModelConverter.timeOffFromFirestore({
            'id': 'to-3',
            'tutorId': 'tutor-1',
            'startAt': 'not-a-date',
            'endAt': Timestamp.fromDate(DateTime.utc(2027, 1, 11)),
          }),
          throwsFormatException,
        );
      });
    });

    group('Booking', () {
      final booking = Booking(
        id: 'booking-1',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Flutter',
        startAt: DateTime.utc(2027, 1, 4, 9),
        endAt: DateTime.utc(2027, 1, 4, 10),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Nusrat Jahan',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );

      test('round-trips Booking with Firestore Timestamps and snapshots', () {
        final firestoreMap = FirestoreModelConverter.bookingToFirestore(
          booking,
        );
        expect(firestoreMap['startAt'], isA<Timestamp>());
        expect(firestoreMap['endAt'], isA<Timestamp>());

        final restored = FirestoreModelConverter.bookingFromFirestore(
          firestoreMap,
        );
        expect(restored.id, booking.id);
        expect(restored.startAt.isUtc, isTrue);
        expect(restored.endAt.isUtc, isTrue);
        expect(restored.tutorNameSnapshot, 'Nusrat Jahan');
        expect(restored.hourlyRateSnapshot, 800.0);
        expect(restored.currencySnapshot, 'BDT');
        expect(restored.status, BookingStatus.upcoming);
      });

      test('defaults missing tutorNameSnapshot to Unknown user', () {
        final firestoreMap = FirestoreModelConverter.bookingToFirestore(booking)
          ..remove('tutorNameSnapshot');

        final restored = FirestoreModelConverter.bookingFromFirestore(
          firestoreMap,
        );
        expect(restored.tutorNameSnapshot, 'Unknown user');
      });

      test('throws FormatException for unknown status or missing fields', () {
        final badStatus = FirestoreModelConverter.bookingToFirestore(booking)
          ..['status'] = 'pending';
        expect(
          () => FirestoreModelConverter.bookingFromFirestore(badStatus),
          throwsFormatException,
        );

        expect(
          () =>
              FirestoreModelConverter.bookingFromFirestore({'id': 'booking-2'}),
          throwsFormatException,
        );
      });
    });

    group('BookingEvent', () {
      test('round-trips BookingEvent with Timestamp and optional reason', () {
        final event = BookingEvent(
          id: 'event-1',
          bookingId: 'booking-1',
          actorId: 'student-1',
          eventType: BookingEventType.bookingCancelled,
          occurredAt: DateTime.utc(2027, 1, 3, 12),
          reason: 'Schedule conflict',
        );

        final firestoreMap = FirestoreModelConverter.bookingEventToFirestore(
          event,
        );
        expect(firestoreMap['occurredAt'], isA<FieldValue>());
        expect(firestoreMap['occurredAt'], FieldValue.serverTimestamp());

        final restored = FirestoreModelConverter.bookingEventFromFirestore({
          ...firestoreMap,
          'occurredAt': Timestamp.fromDate(event.occurredAt.toUtc()),
        });
        expect(restored.id, 'event-1');
        expect(restored.eventType, BookingEventType.bookingCancelled);
        expect(restored.occurredAt, event.occurredAt);
        expect(restored.reason, 'Schedule conflict');
      });

      test('throws FormatException for unknown eventType or bad reason', () {
        expect(
          () => FirestoreModelConverter.bookingEventFromFirestore({
            'id': 'event-2',
            'bookingId': 'booking-1',
            'actorId': 'student-1',
            'eventType': 'unknownEvent',
            'occurredAt': Timestamp.fromDate(DateTime.utc(2027, 1, 3)),
          }),
          throwsFormatException,
        );
        expect(
          () => FirestoreModelConverter.bookingEventFromFirestore({
            'id': 'event-3',
            'bookingId': 'booking-1',
            'actorId': 'student-1',
            'eventType': 'bookingCreated',
            'occurredAt': Timestamp.fromDate(DateTime.utc(2027, 1, 3)),
            'reason': 42,
          }),
          throwsFormatException,
        );
      });
    });
  });
}
