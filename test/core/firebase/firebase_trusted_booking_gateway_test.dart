// ignore_for_file: subtype_of_sealed_class

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/firebase/repositories/firebase_trusted_booking_gateway.dart';
import 'package:tutortime/features/booking/domain/trusted_booking_gateway.dart';

class _FakeFirebaseApp extends Fake implements FirebaseApp {
  @override
  FirebaseOptions get options => const FirebaseOptions(
    apiKey: 'test-api-key',
    appId: '1:123:android:abc',
    messagingSenderId: '123',
    projectId: 'tutortime-dev-1234',
  );
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  _FakeFirebaseAuth([this._user]);

  final User? _user;

  @override
  User? get currentUser => _user;
}

class _FakeUser extends Fake implements User {
  _FakeUser({required this.uid, this.token = 'fake-id-token'});

  @override
  final String uid;

  final String? token;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => token;
}

void main() {
  group('FirebaseTrustedBookingGateway', () {
    test('resolves production and emulator function URIs', () {
      final app = _FakeFirebaseApp();
      final auth = _FakeFirebaseAuth(_FakeUser(uid: 'student-1'));

      final prodGateway = FirebaseTrustedBookingGateway(
        app: app,
        auth: auth,
        emulatorOrigin: '',
      );
      expect(
        prodGateway.resolveFunctionUri().toString(),
        'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/createBooking',
      );

      final emulatorGateway = FirebaseTrustedBookingGateway(
        app: app,
        auth: auth,
        emulatorOrigin: 'http://127.0.0.1:5001/',
      );
      expect(
        emulatorGateway.resolveFunctionUri().toString(),
        'http://127.0.0.1:5001/tutortime-dev-1234/asia-south1/createBooking',
      );
    });

    test(
      'sends authenticated callable payload and parses booking result',
      () async {
        Uri? capturedUri;
        Map<String, String>? capturedHeaders;
        Map<String, dynamic>? capturedBody;

        final gateway = FirebaseTrustedBookingGateway(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(
            _FakeUser(uid: 'student-1', token: 'jwt-123'),
          ),
          emulatorOrigin: '',
          httpInvoker: ({required uri, required headers, required body}) async {
            capturedUri = uri;
            capturedHeaders = headers;
            capturedBody = Map<String, dynamic>.from(jsonDecode(body) as Map);
            return CallableHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'result': {
                  'rebooked': false,
                  'booking': {
                    'id': 'tutor-1_1780282800000000',
                    'studentId': 'student-1',
                    'tutorId': 'tutor-1',
                    'subject': 'Algorithms',
                    'startAt': '2026-06-01T03:00:00.000Z',
                    'endAt': '2026-06-01T04:00:00.000Z',
                    'sessionMinutes': 60,
                    'tutorNameSnapshot': 'Dr. Nadia Rahman',
                    'hourlyRateSnapshot': 45,
                    'currencySnapshot': 'USD',
                    'status': 'upcoming',
                  },
                },
              }),
            );
          },
        );

        final slotStart = DateTime.utc(2026, 6, 1, 3, 0);
        final booking = await gateway.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-1',
          startAt: slotStart,
          subject: 'Algorithms',
          note: '  Need help with graphs  ',
        );

        expect(
          capturedUri.toString(),
          'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/createBooking',
        );
        expect(
          capturedHeaders?[HttpHeaders.authorizationHeader],
          'Bearer jwt-123',
        );
        expect(capturedBody, {
          'data': {
            'tutorId': 'tutor-1',
            'startAtIso': '2026-06-01T03:00:00.000Z',
            'subject': 'Algorithms',
            'note': 'Need help with graphs',
          },
        });
        expect(booking.id, 'tutor-1_1780282800000000');
        expect(booking.status, BookingStatus.upcoming);
        expect(booking.tutorNameSnapshot, 'Dr. Nadia Rahman');
      },
    );

    test('maps ALREADY_EXISTS error to BookingConflictException', () async {
      final gateway = FirebaseTrustedBookingGateway(
        app: _FakeFirebaseApp(),
        auth: _FakeFirebaseAuth(_FakeUser(uid: 'student-1')),
        emulatorOrigin: '',
        httpInvoker: ({required uri, required headers, required body}) async {
          return CallableHttpResponse(
            statusCode: 409,
            body: jsonEncode({
              'error': {
                'status': 'ALREADY_EXISTS',
                'message': 'Just booked, pick another',
              },
            }),
          );
        },
      );

      await expectLater(
        () => gateway.createBooking(
          studentId: 'student-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2026, 6, 1, 3, 0),
        ),
        throwsA(
          isA<BookingConflictException>().having(
            (e) => e.message,
            'message',
            'Just booked, pick another',
          ),
        ),
      );
    });

    test(
      'throws clear error when user token is missing or network times out',
      () async {
        final unauthenticatedGateway = FirebaseTrustedBookingGateway(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(null),
          emulatorOrigin: '',
        );

        await expectLater(
          () => unauthenticatedGateway.createBooking(
            studentId: 'student-1',
            tutorId: 'tutor-1',
            startAt: DateTime.utc(2026, 6, 1, 3, 0),
          ),
          throwsA(isA<StateError>()),
        );

        final timeoutGateway = FirebaseTrustedBookingGateway(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(_FakeUser(uid: 'student-1')),
          emulatorOrigin: '',
          httpInvoker: ({required uri, required headers, required body}) {
            throw TimeoutException('request timed out');
          },
        );

        await expectLater(
          () => timeoutGateway.createBooking(
            studentId: 'student-1',
            tutorId: 'tutor-1',
            startAt: DateTime.utc(2026, 6, 1, 3, 0),
          ),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'preserves FAILED_PRECONDITION overlap and three-booking messages',
      () async {
        for (final message in const [
          'You already have an overlapping session.',
          'You can have at most three upcoming bookings.',
        ]) {
          final gateway = FirebaseTrustedBookingGateway(
            app: _FakeFirebaseApp(),
            auth: _FakeFirebaseAuth(_FakeUser(uid: 'student-1')),
            emulatorOrigin: '',
            httpInvoker:
                ({required uri, required headers, required body}) async {
                  return CallableHttpResponse(
                    statusCode: 400,
                    body: jsonEncode({
                      'error': {
                        'status': 'FAILED_PRECONDITION',
                        'message': message,
                      },
                    }),
                  );
                },
          );

          await expectLater(
            () => gateway.createBooking(
              studentId: 'student-1',
              tutorId: 'tutor-1',
              startAt: DateTime.utc(2026, 6, 1, 3, 0),
            ),
            throwsA(
              isA<StateError>().having((e) => e.message, 'message', message),
            ),
          );
        }
      },
    );

    test('dispatches cancelBooking and rescheduleBooking callables', () async {
      final requestedUris = <String>[];
      final payloads = <Map<String, dynamic>>[];

      final gateway = FirebaseTrustedBookingGateway(
        app: _FakeFirebaseApp(),
        auth: _FakeFirebaseAuth(_FakeUser(uid: 'student-1', token: 'jwt-abc')),
        emulatorOrigin: '',
        httpInvoker: ({required uri, required headers, required body}) async {
          requestedUris.add(uri.toString());
          final decoded = Map<String, dynamic>.from(jsonDecode(body) as Map);
          payloads.add(Map<String, dynamic>.from(decoded['data'] as Map));

          final isReschedule = uri.path.endsWith('rescheduleBooking');
          return CallableHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'result': {
                'booking': {
                  'id': isReschedule ? 'tutor-1_new' : 'tutor-1_old',
                  'studentId': 'student-1',
                  'tutorId': 'tutor-1',
                  'subject': 'Algorithms',
                  'startAt': '2026-06-02T03:00:00.000Z',
                  'endAt': '2026-06-02T04:00:00.000Z',
                  'sessionMinutes': 60,
                  'tutorNameSnapshot': 'Dr. Nadia Rahman',
                  'hourlyRateSnapshot': 45,
                  'currencySnapshot': 'USD',
                  'status': isReschedule ? 'upcoming' : 'cancelled',
                },
              },
            }),
          );
        },
      );

      final cancelled = await gateway.cancelBooking(
        bookingId: 'tutor-1_old',
        reason: 'Conflict',
      );
      expect(cancelled.status, BookingStatus.cancelled);

      final rescheduled = await gateway.rescheduleBooking(
        bookingId: 'tutor-1_old',
        replacementStartAt: DateTime.utc(2026, 6, 2, 3, 0),
      );
      expect(rescheduled.id, 'tutor-1_new');
      expect(rescheduled.status, BookingStatus.upcoming);

      expect(requestedUris, [
        'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/cancelBooking',
        'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/rescheduleBooking',
      ]);
      expect(payloads[0], {'bookingId': 'tutor-1_old', 'reason': 'Conflict'});
      expect(payloads[1], {
        'bookingId': 'tutor-1_old',
        'replacementStartAtIso': '2026-06-02T03:00:00.000Z',
      });
    });

    test(
      'dispatches updateBookingOutcome callable for completed and noShow',
      () async {
        final requestedUris = <String>[];
        final payloads = <Map<String, dynamic>>[];

        final gateway = FirebaseTrustedBookingGateway(
          app: _FakeFirebaseApp(),
          auth: _FakeFirebaseAuth(
            _FakeUser(uid: 'tutor-1', token: 'jwt-tutor'),
          ),
          emulatorOrigin: '',
          httpInvoker: ({required uri, required headers, required body}) async {
            requestedUris.add(uri.toString());
            final decoded = Map<String, dynamic>.from(jsonDecode(body) as Map);
            final data = Map<String, dynamic>.from(decoded['data'] as Map);
            payloads.add(data);

            return CallableHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'result': {
                  'booking': {
                    'id': 'tutor-1_slot',
                    'studentId': 'student-1',
                    'tutorId': 'tutor-1',
                    'subject': 'Algorithms',
                    'startAt': '2026-06-01T03:00:00.000Z',
                    'endAt': '2026-06-01T04:00:00.000Z',
                    'sessionMinutes': 60,
                    'tutorNameSnapshot': 'Dr. Nadia Rahman',
                    'hourlyRateSnapshot': 45,
                    'currencySnapshot': 'USD',
                    'status': data['outcome'],
                  },
                },
              }),
            );
          },
        );

        final completed = await gateway.finalizeBookingOutcome(
          bookingId: 'tutor-1_slot',
          status: BookingStatus.completed,
        );
        expect(completed.status, BookingStatus.completed);

        final noShow = await gateway.finalizeBookingOutcome(
          bookingId: 'tutor-1_slot',
          status: BookingStatus.noShow,
          reason: 'Student absent',
        );
        expect(noShow.status, BookingStatus.noShow);

        expect(requestedUris, [
          'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/updateBookingOutcome',
          'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/updateBookingOutcome',
        ]);
        expect(payloads[0], {
          'bookingId': 'tutor-1_slot',
          'outcome': 'completed',
        });
        expect(payloads[1], {
          'bookingId': 'tutor-1_slot',
          'outcome': 'noShow',
          'reason': 'Student absent',
        });
      },
    );

    test('dispatches updateBookingOutcome callable for completed and noShow', () async {
      final requestedUris = <String>[];
      final payloads = <Map<String, dynamic>>[];

      final gateway = FirebaseTrustedBookingGateway(
        app: _FakeFirebaseApp(),
        auth: _FakeFirebaseAuth(_FakeUser(uid: 'tutor-1', token: 'jwt-tutor')),
        emulatorOrigin: '',
        httpInvoker: ({required uri, required headers, required body}) async {
          requestedUris.add(uri.toString());
          final decoded = Map<String, dynamic>.from(jsonDecode(body) as Map);
          final data = Map<String, dynamic>.from(decoded['data'] as Map);
          payloads.add(data);

          return CallableHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'result': {
                'booking': {
                  'id': 'tutor-1_slot',
                  'studentId': 'student-1',
                  'tutorId': 'tutor-1',
                  'subject': 'Algorithms',
                  'startAt': '2026-06-01T03:00:00.000Z',
                  'endAt': '2026-06-01T04:00:00.000Z',
                  'sessionMinutes': 60,
                  'tutorNameSnapshot': 'Dr. Nadia Rahman',
                  'hourlyRateSnapshot': 45,
                  'currencySnapshot': 'USD',
                  'status': data['outcome'],
                },
              },
            }),
          );
        },
      );

      final completed = await gateway.finalizeBookingOutcome(
        bookingId: 'tutor-1_slot',
        status: BookingStatus.completed,
      );
      expect(completed.status, BookingStatus.completed);

      final noShow = await gateway.finalizeBookingOutcome(
        bookingId: 'tutor-1_slot',
        status: BookingStatus.noShow,
        reason: 'Student absent',
      );
      expect(noShow.status, BookingStatus.noShow);

      expect(requestedUris, [
        'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/updateBookingOutcome',
        'https://asia-south1-tutortime-dev-1234.cloudfunctions.net/updateBookingOutcome',
      ]);
      expect(payloads[0], {'bookingId': 'tutor-1_slot', 'outcome': 'completed'});
      expect(payloads[1], {
        'bookingId': 'tutor-1_slot',
        'outcome': 'noShow',
        'reason': 'Student absent',
      });
    });
  });
}
