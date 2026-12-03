import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../features/booking/domain/trusted_booking_gateway.dart';
import '../../domain/booking.dart';
import '../../domain/booking_status.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Raw HTTP response returned by a Firebase Callable HTTPS endpoint.
class CallableHttpResponse {
  const CallableHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

/// Signature for dispatching HTTP POST requests to a callable function URI.
typedef CallableHttpInvoker = Future<CallableHttpResponse> Function({
  required Uri uri,
  required Map<String, String> headers,
  required String body,
});

/// Calls the `createBooking` HTTPS Callable Cloud Function to atomically
/// validate availability, lock the deterministic slot, and write booking
/// state and events inside a Firestore transaction.
class FirebaseTrustedBookingGateway implements TrustedBookingGateway {
  FirebaseTrustedBookingGateway({
    required this.app,
    required this.auth,
    this.region = defaultRegion,
    String? emulatorOrigin,
    Uri? functionUri,
    Future<String?> Function()? idTokenProvider,
    CallableHttpInvoker? httpInvoker,
  }) : _emulatorOrigin = emulatorOrigin ?? _defaultEmulatorOrigin,
       _functionUriOverride = functionUri,
       _tokenProvider = idTokenProvider,
       _httpInvoker = httpInvoker ?? _defaultHttpInvoker;

  static const String defaultRegion = 'asia-south1';
  static const String createBookingFunctionName = 'createBooking';
  static const String cancelBookingFunctionName = 'cancelBooking';
  static const String rescheduleBookingFunctionName = 'rescheduleBooking';
  static const String updateBookingOutcomeFunctionName = 'updateBookingOutcome';
  static const String _defaultEmulatorOrigin = String.fromEnvironment(
    'FUNCTIONS_EMULATOR_ORIGIN',
  );

  final FirebaseApp app;
  final FirebaseAuth auth;
  final String region;
  final String _emulatorOrigin;
  final Uri? _functionUriOverride;
  final Future<String?> Function()? _tokenProvider;
  final CallableHttpInvoker _httpInvoker;

  Uri resolveFunctionUri([String functionName = createBookingFunctionName]) {
    if (_functionUriOverride != null) {
      return _functionUriOverride;
    }
    final projectId = app.options.projectId.trim();
    if (projectId.isEmpty) {
      throw StateError('Firebase projectId is missing for booking function.');
    }

    final trimmedEmulator = _emulatorOrigin.trim();
    if (trimmedEmulator.isNotEmpty) {
      final base = trimmedEmulator.endsWith('/')
          ? trimmedEmulator.substring(0, trimmedEmulator.length - 1)
          : trimmedEmulator;
      return Uri.parse('$base/$projectId/$region/$functionName');
    }

    return Uri.https('$region-$projectId.cloudfunctions.net', '/$functionName');
  }

  @override
  Future<Booking> createBooking({
    required String studentId,
    required String tutorId,
    required DateTime startAt,
    String? subject,
    String? note,
  }) {
    return runFirebaseOperation(() async {
      if (studentId.trim().isEmpty) {
        throw StateError('A student must be signed in to book.');
      }
      if (tutorId.trim().isEmpty) {
        throw ArgumentError('Tutor ID is required.');
      }

      return _invokeBookingCallable(
        functionName: createBookingFunctionName,
        missingTokenMessage: 'Authentication is required to create a booking.',
        dataPayload: {
          'tutorId': tutorId.trim(),
          'startAtIso': startAt.toUtc().toIso8601String(),
          if (subject != null && subject.trim().isNotEmpty)
            'subject': subject.trim(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    });
  }

  @override
  Future<Booking> cancelBooking({required String bookingId, String? reason}) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        throw ArgumentError('Booking ID is required.');
      }

      return _invokeBookingCallable(
        functionName: cancelBookingFunctionName,
        missingTokenMessage: 'Authentication is required to cancel a booking.',
        dataPayload: {
          'bookingId': trimmedId,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
    });
  }

  @override
  Future<Booking> rescheduleBooking({
    required String bookingId,
    required DateTime replacementStartAt,
    String? note,
  }) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        throw ArgumentError('Booking ID is required.');
      }

      return _invokeBookingCallable(
        functionName: rescheduleBookingFunctionName,
        missingTokenMessage:
            'Authentication is required to reschedule a booking.',
        dataPayload: {
          'bookingId': trimmedId,
          'replacementStartAtIso': replacementStartAt.toUtc().toIso8601String(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
    });
  }

  @override
  Future<Booking> finalizeBookingOutcome({
    required String bookingId,
    required BookingStatus status,
    String? reason,
  }) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        throw ArgumentError('Booking ID is required.');
      }
      final outcome = switch (status) {
        BookingStatus.completed => 'completed',
        BookingStatus.noShow => 'noShow',
        _ => throw ArgumentError(
          'Booking outcome must be completed or noShow.',
        ),
      };

      return _invokeBookingCallable(
        functionName: updateBookingOutcomeFunctionName,
        missingTokenMessage:
            'Authentication is required to finalize a booking.',
        dataPayload: {
          'bookingId': trimmedId,
          'outcome': outcome,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
    });
  }

  Future<Booking> _invokeBookingCallable({
    required String functionName,
    required String missingTokenMessage,
    required Map<String, dynamic> dataPayload,
  }) async {
    final idToken = await (_tokenProvider != null
        ? _tokenProvider()
        : auth.currentUser?.getIdToken());
    if (idToken == null || idToken.trim().isEmpty) {
      throw StateError(missingTokenMessage);
    }

    final CallableHttpResponse response;
    try {
      response = await _httpInvoker(
        uri: resolveFunctionUri(functionName),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
          HttpHeaders.acceptHeader: 'application/json',
          HttpHeaders.authorizationHeader: 'Bearer ${idToken.trim()}',
        },
        body: jsonEncode({'data': dataPayload}),
      );
    } on TimeoutException {
      throw StateError('Booking request timed out. Please try again.');
    } on SocketException {
      throw StateError('Unable to reach booking service. Check your network.');
    }

    final decoded = _decodeJsonMap(response.body);
    final errorPayload = decoded['error'];
    if (errorPayload is Map) {
      throw _mapCallableError(
        Map<String, dynamic>.from(errorPayload),
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Booking request failed with status ${response.statusCode}.',
      );
    }

    final result = decoded['result'];
    if (result is! Map) {
      throw const FormatException(
        'Booking service response did not include a result object.',
      );
    }
    final resultMap = Map<String, dynamic>.from(result);
    final rawBooking = resultMap['booking'];
    if (rawBooking is! Map) {
      throw const FormatException(
        'Booking service response did not include booking data.',
      );
    }

    return FirestoreModelConverter.bookingFromFirestore(
      Map<String, dynamic>.from(rawBooking),
    );
  }

  static Map<String, dynamic> _decodeJsonMap(String rawBody) {
    if (rawBody.trim().isEmpty) {
      return const <String, dynamic>{};
    }
    final decoded = jsonDecode(rawBody);
    if (decoded is! Map) {
      throw const FormatException(
        'Expected a JSON object from booking server.',
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Error _mapCallableError(
    Map<String, dynamic> error, {
    required int statusCode,
  }) {
    final status = (error['status'] as String?)?.trim().toUpperCase() ?? '';
    final rawMessage = (error['message'] as String?)?.trim() ?? '';

    if (status == 'ALREADY_EXISTS' ||
        rawMessage.contains('Just booked, pick another')) {
      return BookingConflictException(
        rawMessage.isNotEmpty ? rawMessage : 'Just booked, pick another',
      );
    }

    if (rawMessage.isNotEmpty) {
      if (status == 'INVALID_ARGUMENT') {
        return ArgumentError(rawMessage);
      }
      return StateError(rawMessage);
    }

    return switch (status) {
      'UNAUTHENTICATED' => StateError('Sign in to create a booking.'),
      'PERMISSION_DENIED' => StateError(
        'Only authenticated students can create bookings.',
      ),
      _ => StateError('Booking request failed ($statusCode).'),
    };
  }

  static Future<CallableHttpResponse> _defaultHttpInvoker({
    required Uri uri,
    required Map<String, String> headers,
    required String body,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client
          .postUrl(uri)
          .timeout(const Duration(seconds: 15));
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      final responseBody = await utf8.decodeStream(response);
      return CallableHttpResponse(
        statusCode: response.statusCode,
        body: responseBody,
      );
    } finally {
      client.close(force: true);
    }
  }
}
