import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/booking.dart';
import '../../domain/booking_event.dart';
import '../../domain/repositories/booking_repository.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [BookingRepository] storing bookings under
/// `/bookings/{bookingId}`, prior snapshots under `/bookings/{bookingId}/history`,
/// and immutable lifecycle events under `/booking_events/{eventId}`.
class FirebaseBookingRepository implements BookingRepository {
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

    return _firestore
        .collection(FirestoreCollections.bookings)
        .where('studentId', isEqualTo: trimmedId)
        .orderBy('startAt', descending: true)
        .limit(effectiveLimit)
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
  Future<List<Booking>> getBookingsForTutor(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return const <Booking>[];
      }

      final snapshot = await _firestore
          .collection(FirestoreCollections.bookings)
          .where('tutorId', isEqualTo: trimmedId)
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

      final batch = _firestore.batch();

      for (final booking in bookings) {
        final bookingRef = _firestore
            .collection(FirestoreCollections.bookings)
            .doc(booking.id);

        final existing = await bookingRef.get();
        final existingData = existing.data();
        if (existing.exists && existingData != null) {
          final archivedData = Map<String, dynamic>.from(existingData);
          archivedData['id'] ??= existing.id;
          archivedData['archivedAt'] = FieldValue.serverTimestamp();
          archivedData['archivedOrder'] = _historySequence++;
          batch.set(
            bookingRef.collection(FirestoreCollections.bookingHistory).doc(),
            archivedData,
          );
        }

        batch.set(
          bookingRef,
          FirestoreModelConverter.bookingToFirestore(booking),
        );
      }

      for (final event in events) {
        final eventRef = _firestore
            .collection(FirestoreCollections.bookingEvents)
            .doc(event.id);
        batch.set(
          eventRef,
          FirestoreModelConverter.bookingEventToFirestore(event),
        );
      }

      await batch.commit();
    });
  }
}
