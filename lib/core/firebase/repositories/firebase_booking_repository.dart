import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../features/booking/domain/trusted_booking_gateway.dart';
import '../../domain/booking.dart';
import '../../domain/booking_event.dart';
import '../../domain/booking_status.dart';
import '../../domain/repositories/booking_repository.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [BookingRepository] storing bookings under
/// `/bookings/{bookingId}`, prior snapshots under `/bookings/{bookingId}/history`,
/// and immutable lifecycle events under `/booking_events/{eventId}`.
class FirebaseBookingRepository
    implements BookingRepository, BookedSlotReadRepository {
  FirebaseBookingRepository({required this._firestore, this.queryLimit = 30});

  final FirebaseFirestore _firestore;
  final int queryLimit;
  int _historySequence = 0;

  @override
  Future<Booking?> getBookingById(String bookingId) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        return null;
      }

      try {
        final doc = await _firestore
            .collection(FirestoreCollections.bookings)
            .doc(trimmedId)
            .get();

        final data = doc.data();
        if (!doc.exists || data == null) {
          return null;
        }

        return FirestoreModelConverter.bookingFromFirestore(
          data,
          documentId: doc.id,
        );
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') {
          rethrow;
        }
        final slotDoc = await _firestore
            .collection(FirestoreCollections.bookedSlots)
            .doc(trimmedId)
            .get();
        final slotData = slotDoc.data();
        if (!slotDoc.exists || slotData == null) {
          return null;
        }
        return _bookingFromSlotWindow(slotData, documentId: slotDoc.id);
      }
    });
  }

  @override
  Future<List<Booking>> getBookingHistory(String bookingId) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        return const <Booking>[];
      }

      final bookingRef = _firestore
          .collection(FirestoreCollections.bookings)
          .doc(trimmedId);

      final historySnapshot = await bookingRef
          .collection(FirestoreCollections.bookingHistory)
          .limit(queryLimit)
          .get();

      final historyEntries = historySnapshot.docs.toList()
        ..sort((a, b) {
          final orderA = (a.data()['archivedOrder'] as num?)?.toInt() ?? 0;
          final orderB = (b.data()['archivedOrder'] as num?)?.toInt() ?? 0;
          return orderA.compareTo(orderB);
        });

      final results = <Booking>[
        for (final doc in historyEntries)
          FirestoreModelConverter.bookingFromFirestore(
            doc.data(),
            documentId: trimmedId,
          ),
      ];

      final currentDoc = await bookingRef.get();
      final currentData = currentDoc.data();
      if (currentDoc.exists && currentData != null) {
        results.add(
          FirestoreModelConverter.bookingFromFirestore(
            currentData,
            documentId: currentDoc.id,
          ),
        );
      }

      return List<Booking>.unmodifiable(results);
    });
  }

  @override
  Future<List<Booking>> getBookingsForStudent(String studentId) {
    return runFirebaseOperation(() async {
      final trimmedId = studentId.trim();
      if (trimmedId.isEmpty) {
        return const <Booking>[];
      }

      final snapshot = await _firestore
          .collection(FirestoreCollections.bookings)
          .where('studentId', isEqualTo: trimmedId)
          .orderBy('startAt', descending: true)
          .limit(queryLimit)
          .get();

      final bookings = snapshot.docs
          .map(
            (doc) => FirestoreModelConverter.bookingFromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();

      return List<Booking>.unmodifiable(bookings);
    });
  }

  @override
  Stream<List<Booking>> watchBookingsForStudent(
    String studentId, {
    int limit = 30,
  }) {
    final trimmedId = studentId.trim();
    if (trimmedId.isEmpty) {
      return Stream.value(const <Booking>[]);
    }

    final effectiveLimit = limit <= 0 ? queryLimit : limit;

    final query = _firestore
        .collection(FirestoreCollections.bookings)
        .where('studentId', isEqualTo: trimmedId)
        .orderBy('startAt', descending: true)
        .limit(effectiveLimit);

    return _watchBookingsQuery(query);
  }

  @override
  Future<List<Booking>> getBookingsForTutor(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return const <Booking>[];
      }

      try {
        final snapshot = await _firestore
            .collection(FirestoreCollections.bookings)
            .where('tutorId', isEqualTo: trimmedId)
            .orderBy('startAt', descending: false)
            .limit(queryLimit)
            .get();

        final bookings = snapshot.docs
            .map(
              (doc) => FirestoreModelConverter.bookingFromFirestore(
                doc.data(),
                documentId: doc.id,
              ),
            )
            .toList();

        return List<Booking>.unmodifiable(bookings);
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') {
          rethrow;
        }
        final slotSnapshot = await _firestore
            .collection(FirestoreCollections.bookedSlots)
            .where('tutorId', isEqualTo: trimmedId)
            .limit(queryLimit)
            .get();

        final bookings =
            slotSnapshot.docs
                .map(
                  (doc) =>
                      _bookingFromSlotWindow(doc.data(), documentId: doc.id),
                )
                .toList()
              ..sort((a, b) => a.startAt.compareTo(b.startAt));

        return List<Booking>.unmodifiable(bookings);
      }
    });
  }

  @override
  Future<List<Booking>> getBookedSlotsForTutor(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return const <Booking>[];
      }

      final slotSnapshot = await _firestore
          .collection(FirestoreCollections.bookedSlots)
          .where('tutorId', isEqualTo: trimmedId)
          .limit(queryLimit)
          .get();

      final bookings =
          slotSnapshot.docs
              .map(
                (doc) =>
                    _bookingFromSlotWindow(doc.data(), documentId: doc.id),
              )
              .toList()
            ..sort((a, b) => a.startAt.compareTo(b.startAt));

      return List<Booking>.unmodifiable(bookings);
    });
  }

  @override
  Future<Booking?> getBookedSlotById(String bookingId) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        return null;
      }

      final slotDoc = await _firestore
          .collection(FirestoreCollections.bookedSlots)
          .doc(trimmedId)
          .get();
      final slotData = slotDoc.data();
      if (!slotDoc.exists || slotData == null) {
        return null;
      }
      return _bookingFromSlotWindow(slotData, documentId: slotDoc.id);
    });
  }

  @override
  Stream<List<Booking>> watchBookingsForTutor(
    String tutorId, {
    DateTime? rangeStartUtc,
    DateTime? rangeEndUtc,
    int limit = 30,
  }) {
    final trimmedId = tutorId.trim();
    if (trimmedId.isEmpty) {
      return Stream.value(const <Booking>[]);
    }

    final effectiveLimit = limit <= 0 ? queryLimit : limit;
    Query<Map<String, dynamic>> query = _firestore
        .collection(FirestoreCollections.bookings)
        .where('tutorId', isEqualTo: trimmedId);

    if (rangeStartUtc != null) {
      query = query.where(
        'startAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(rangeStartUtc.toUtc()),
      );
    }
    if (rangeEndUtc != null) {
      query = query.where(
        'startAt',
        isLessThan: Timestamp.fromDate(rangeEndUtc.toUtc()),
      );
    }

    query = query.orderBy('startAt', descending: false).limit(effectiveLimit);

    return _watchBookingsQuery(query);
  }

  /// Resolves user display names from `/users/{userId}` in chunks of 10,
  /// defaulting missing or blank names to `'Unknown user'`.
  Future<Map<String, String>> getUserNamesByIds(Iterable<String> userIds) {
    return runFirebaseOperation(() async {
      final ids = userIds
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      if (ids.isEmpty) {
        return const <String, String>{};
      }

      final resolved = <String, String>{
        for (final id in ids) id: 'Unknown user',
      };

      final snapshots = await Future.wait(
        ids.map((id) async {
          try {
            return await _firestore
                .collection(FirestoreCollections.users)
                .doc(id)
                .get();
          } on FirebaseException {
            return null;
          }
        }),
      );

      for (final doc in snapshots) {
        if (doc == null) continue;
        final data = doc.data();
        if (!doc.exists || data == null) continue;
        final rawName = data['name'];
        final trimmedName = rawName is String ? rawName.trim() : '';
        if (trimmedName.isNotEmpty) {
          resolved[doc.id] = trimmedName;
        }
      }

      return Map<String, String>.unmodifiable(resolved);
    });
  }

  Stream<List<Booking>> _watchBookingsQuery(Query<Map<String, dynamic>> query) {
    return query
        .snapshots()
        .map(
          (snapshot) => List<Booking>.unmodifiable(
            snapshot.docs.map(
              (doc) => FirestoreModelConverter.bookingFromFirestore(
                doc.data(),
                documentId: doc.id,
              ),
            ),
          ),
        )
        .handleError((Object error, StackTrace stackTrace) {
          if (error is FirebaseException) {
            if (error.code == 'unavailable' ||
                error.code == 'network-request-failed') {
              Error.throwWithStackTrace(
                StateError(
                  'You appear to be offline. Reconnect to sync your bookings.',
                ),
                stackTrace,
              );
            }
            final message = error.message?.trim();
            Error.throwWithStackTrace(
              StateError(
                message != null && message.isNotEmpty
                    ? message
                    : 'Unable to load bookings (${error.code}).',
              ),
              stackTrace,
            );
          }
          Error.throwWithStackTrace(error, stackTrace);
        });
  }

  @override
  Future<List<BookingEvent>> getBookingEvents(String bookingId) {
    return runFirebaseOperation(() async {
      final trimmedId = bookingId.trim();
      if (trimmedId.isEmpty) {
        return const <BookingEvent>[];
      }

      final snapshot = await _firestore
          .collection(FirestoreCollections.bookingEvents)
          .where('bookingId', isEqualTo: trimmedId)
          .limit(queryLimit)
          .get();

      final events = snapshot.docs
          .map(
            (doc) => FirestoreModelConverter.bookingEventFromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();

      return List<BookingEvent>.unmodifiable(events);
    });
  }

  @override
  Future<void> saveChanges({
    required List<Booking> bookings,
    required List<BookingEvent> events,
  }) {
    return runFirebaseOperation(() async {
      for (final booking in bookings) {
        if (booking.id.trim().isEmpty) {
          throw ArgumentError('Booking ID cannot be empty.');
        }
      }

      for (final event in events) {
        if (event.id.trim().isEmpty) {
          throw ArgumentError('Booking event ID cannot be empty.');
        }
      }

      if (bookings.isEmpty && events.isEmpty) {
        return;
      }

      try {
        await _firestore.runTransaction((transaction) async {
          final existingBookingsToArchive = <String, Map<String, dynamic>>{};

          // Read phase (all transaction.get calls must precede writes).
          for (final booking in bookings) {
            final bookingRef = _firestore
                .collection(FirestoreCollections.bookings)
                .doc(booking.id);
            final bookedSlotRef = _firestore
                .collection(FirestoreCollections.bookedSlots)
                .doc(booking.id);

            final slotDoc = await transaction.get(bookedSlotRef);
            final slotData = slotDoc.data();
            if (slotDoc.exists && slotData != null) {
              if (booking.status == BookingStatus.upcoming &&
                  slotData['status'] != BookingStatus.cancelled.name) {
                throw BookingConflictException();
              }
              try {
                final existing = await transaction.get(bookingRef);
                final existingData = existing.data();
                if (existing.exists && existingData != null) {
                  existingBookingsToArchive[booking.id] =
                      Map<String, dynamic>.from(existingData);
                }
              } on FirebaseException catch (error) {
                if (error.code != 'permission-denied') {
                  rethrow;
                }
              }
            }
          }

          // Write phase.
          for (final booking in bookings) {
            final bookingRef = _firestore
                .collection(FirestoreCollections.bookings)
                .doc(booking.id);
            final bookedSlotRef = _firestore
                .collection(FirestoreCollections.bookedSlots)
                .doc(booking.id);

            final archivedData = existingBookingsToArchive[booking.id];
            if (archivedData != null) {
              archivedData['id'] ??= bookingRef.id;
              archivedData['archivedAt'] = FieldValue.serverTimestamp();
              archivedData['archivedOrder'] = _historySequence++;
              transaction.set(
                bookingRef
                    .collection(FirestoreCollections.bookingHistory)
                    .doc(),
                archivedData,
              );
            }

            transaction.set(
              bookingRef,
              FirestoreModelConverter.bookingToFirestore(booking),
            );
            transaction.set(bookedSlotRef, {
              'id': booking.id,
              'tutorId': booking.tutorId,
              'startAt': Timestamp.fromDate(booking.startAt.toUtc()),
              'endAt': Timestamp.fromDate(booking.endAt.toUtc()),
              'status': booking.status.name,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          for (final event in events) {
            final eventRef = _firestore
                .collection(FirestoreCollections.bookingEvents)
                .doc(event.id);
            transaction.set(
              eventRef,
              FirestoreModelConverter.bookingEventToFirestore(event),
            );
          }
        });
      } on FirebaseException catch (error) {
        if (bookings.any((b) => b.status == BookingStatus.upcoming)) {
          if (error.code == 'already-exists' || error.code == 'aborted') {
            throw BookingConflictException();
          }
          if (error.code == 'permission-denied') {
            for (final booking in bookings.where(
              (b) => b.status == BookingStatus.upcoming,
            )) {
              try {
                final slotDoc = await _firestore
                    .collection(FirestoreCollections.bookedSlots)
                    .doc(booking.id)
                    .get();
                final slotData = slotDoc.data();
                if (slotDoc.exists &&
                    slotData != null &&
                    slotData['status'] != BookingStatus.cancelled.name) {
                  throw BookingConflictException();
                }
              } on FirebaseException {
                // Keep genuine auth/authorization failures visible.
              }
            }
          }
        }
        rethrow;
      }
    });
  }

  Booking _bookingFromSlotWindow(
    Map<String, dynamic> data, {
    required String documentId,
  }) {
    return FirestoreModelConverter.bookingFromFirestore({
      ...data,
      'id': data['id'] ?? documentId,
      'studentId': data['studentId'] ?? 'unknown-student',
      'subject': data['subject'] ?? 'Session',
      'sessionMinutes': data['sessionMinutes'] ?? 60,
      'tutorNameSnapshot': data['tutorNameSnapshot'] ?? 'Unknown user',
      'hourlyRateSnapshot': data['hourlyRateSnapshot'] ?? 0,
      'currencySnapshot': data['currencySnapshot'] ?? 'BDT',
    }, documentId: documentId);
  }
}
