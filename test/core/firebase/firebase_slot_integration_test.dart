// ignore_for_file: subtype_of_sealed_class

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/domain/availability_interval.dart';
import 'package:tutortime/core/domain/booking.dart';
import 'package:tutortime/core/domain/booking_event.dart';
import 'package:tutortime/core/domain/booking_event_type.dart';
import 'package:tutortime/core/domain/booking_status.dart';
import 'package:tutortime/core/domain/time_off.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/weekly_availability.dart';
import 'package:tutortime/core/firebase/repositories/firebase_availability_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_booking_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_tutor_repository.dart';
import 'package:tutortime/features/booking/data/slot_generation_service.dart';
import 'package:tutortime/features/booking/slot_provider.dart';

class _InMemoryFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, Map<String, dynamic>>> collections = {};
  int _autoId = 1;

  Map<String, Map<String, dynamic>> collectionData(String path) {
    return collections.putIfAbsent(path, () => {});
  }

  String nextAutoId() => 'auto-${_autoId++}';

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(this, collectionPath);
  }

  @override
  WriteBatch batch() => _FakeWriteBatch();

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final tx = _FakeTransaction();
    final result = await transactionHandler(tx);
    tx.commit();
    return result;
  }
}

class _FakeCollectionReference extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this._store, this._path);

  final _InMemoryFirestore _store;
  final String _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return _FakeDocumentReference(_store, _path, path ?? _store.nextAutoId());
  }

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    return _FakeQuery(
      _store,
      _path,
      equalsField: field is String ? field : field.toString(),
      equalsValue: isEqualTo,
    );
  }
}

class _FakeQuery extends Fake implements Query<Map<String, dynamic>> {
  _FakeQuery(
    this._store,
    this._path, {
    this.equalsField,
    this.equalsValue,
    this.limitCount,
    this.orderByField,
    this.descending = false,
  });

  final _InMemoryFirestore _store;
  final String _path;
  final String? equalsField;
  final Object? equalsValue;
  final int? limitCount;
  final String? orderByField;
  final bool descending;

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    return _FakeQuery(
      _store,
      _path,
      equalsField: equalsField,
      equalsValue: equalsValue,
      limitCount: limitCount,
      orderByField: field is String ? field : null,
      descending: descending,
    );
  }

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    return _FakeQuery(
      _store,
      _path,
      equalsField: equalsField,
      equalsValue: equalsValue,
      limitCount: limit,
      orderByField: orderByField,
      descending: descending,
    );
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    var entries = _store.collectionData(_path).entries.where((entry) {
      if (equalsField == null) return true;
      return entry.value[equalsField] == equalsValue;
    }).toList();
    if (orderByField != null) {
      entries.sort((a, b) {
        final av = a.value[orderByField!];
        final bv = b.value[orderByField!];
        if (av is Timestamp && bv is Timestamp) {
          return av.compareTo(bv);
        }
        return '$av'.compareTo('$bv');
      });
      if (descending) {
        entries = entries.reversed.toList();
      }
    }
    final bounded = limitCount != null ? entries.take(limitCount!) : entries;
    final docs = bounded
        .map(
          (entry) => _FakeQueryDocumentSnapshot(
            entry.key,
            Map<String, dynamic>.from(entry.value),
          ),
        )
        .toList();
    return _FakeQuerySnapshot(docs);
  }
}

class _FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentReference(this._store, this._collectionPath, this.id);

  final _InMemoryFirestore _store;
  final String _collectionPath;

  @override
  final String id;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(
      _store,
      '$_collectionPath/$id/$collectionPath',
    );
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    final data = _store.collectionData(_collectionPath)[id];
    return _FakeDocumentSnapshot(
      id,
      data == null ? null : Map<String, dynamic>.from(data),
    );
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    applySet(data, options);
  }

  void applySet(Map<String, dynamic> data, [SetOptions? options]) {
    final collection = _store.collectionData(_collectionPath);
    final resolved = <String, dynamic>{
      for (final entry in data.entries)
        entry.key: entry.value is FieldValue ? Timestamp.now() : entry.value,
    };
    if (options?.merge == true && collection.containsKey(id)) {
      collection[id] = {...collection[id]!, ...resolved};
    } else {
      collection[id] = resolved;
    }
  }
}

class _FakeWriteBatch extends Fake implements WriteBatch {
  final List<void Function()> _operations = [];

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) {
    final ref = document as _FakeDocumentReference;
    final map = Map<String, dynamic>.from(data as Map);
    _operations.add(() => ref.applySet(map, options));
  }

  @override
  Future<void> commit() async {
    for (final operation in _operations) {
      operation();
    }
  }
}

class _FakeTransaction extends Fake implements Transaction {
  final List<void Function()> _operations = [];

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async {
    final ref = documentReference as _FakeDocumentReference;
    return await ref.get() as DocumentSnapshot<T>;
  }

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    final ref = documentReference as _FakeDocumentReference;
    final map = Map<String, dynamic>.from(data as Map);
    _operations.add(() => ref.applySet(map, options));
    return this;
  }

  void commit() {
    for (final operation in _operations) {
      operation();
    }
  }
}

class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot(this.id, this._data);

  @override
  final String id;

  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;
}

class _FakeQueryDocumentSnapshot extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  _FakeQueryDocumentSnapshot(this.id, this._data);

  @override
  final String id;

  final Map<String, dynamic> _data;

  @override
  bool get exists => true;

  @override
  Map<String, dynamic> data() => _data;
}

class _FakeQuerySnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  _FakeQuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
}

void main() {
  group('Firebase 14-day slot generation integration', () {
    test('generates slots from persisted Firestore availability, time-off, and active bookings', () async {
      final firestore = _InMemoryFirestore();
      final tutorRepo = FirebaseTutorRepository(firestore: firestore);
      final availabilityRepo = FirebaseAvailabilityRepository(
        firestore: firestore,
      );
      final bookingRepo = FirebaseBookingRepository(firestore: firestore);

      const tutorId = 'tutor-ny';
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: tutorId,
          subjects: ['Mathematics'],
          biography: 'NY Tutor',
          sessionMinutes: 60,
          hourlyRate: 50,
          currency: 'USD',
        ),
      );

      // New York springs forward on Sunday 2026-03-08 (01:59 -> 03:00).
      // Intervals: 01:00..05:00 local (02:00..03:00 doesn't exist).
      await availabilityRepo.saveWeeklyAvailability(
        WeeklyAvailability(
          tutorId: tutorId,
          dayOfWeek: DateTime.sunday,
          intervals: const [
            AvailabilityInterval(startMinute: 60, endMinute: 300),
          ],
          timeZoneId: 'America/New_York',
        ),
      );

      // Block 03:00..04:00 EDT (07:00..08:00 UTC) via time-off.
      await availabilityRepo.saveTimeOff(
        TimeOff(
          id: 'off-1',
          tutorId: tutorId,
          startAt: DateTime.utc(2026, 3, 8, 7),
          endAt: DateTime.utc(2026, 3, 8, 8),
          reason: 'Blocked',
        ),
      );

      // Book 04:00..05:00 EDT (08:00..09:00 UTC) on 2026-03-08,
      // and keep a cancelled booking at 03:00..04:00 EDT on 2026-03-15.
      final activeBooking = Booking(
        id: 'b-active',
        studentId: 'student-1',
        tutorId: tutorId,
        subject: 'Mathematics',
        startAt: DateTime.utc(2026, 3, 8, 8),
        endAt: DateTime.utc(2026, 3, 8, 9),
        sessionMinutes: 60,
        tutorNameSnapshot: 'NY Tutor',
        hourlyRateSnapshot: 50,
        currencySnapshot: 'USD',
        status: BookingStatus.upcoming,
      );
      final cancelledBooking = Booking(
        id: 'b-cancelled',
        studentId: 'student-2',
        tutorId: tutorId,
        subject: 'Mathematics',
        startAt: DateTime.utc(2026, 3, 15, 7),
        endAt: DateTime.utc(2026, 3, 15, 8),
        sessionMinutes: 60,
        tutorNameSnapshot: 'NY Tutor',
        hourlyRateSnapshot: 50,
        currencySnapshot: 'USD',
        status: BookingStatus.cancelled,
      );

      await bookingRepo.saveChanges(
        bookings: [activeBooking, cancelledBooking],
        events: [
          BookingEvent(
            id: 'e-1',
            bookingId: 'b-active',
            actorId: 'student-1',
            eventType: BookingEventType.bookingCreated,
            occurredAt: DateTime.utc(2026, 3, 7, 12),
          ),
        ],
      );

      final slotProvider = SlotProvider(
        availabilityRepository: availabilityRepo,
        tutorRepository: tutorRepo,
        bookingRepository: bookingRepo,
        slotGenerationService: SlotGenerationService(),
      );

      // Now is 2026-03-08 05:30 UTC (00:30 EST) -> 1-hour cutoff is 06:30 UTC.
      // 01:00 EST = 06:00 UTC (excluded by 1-hour cutoff).
      // 02:00 EDT skipped by DST spring-forward.
      // 03:00 EDT = 07:00 UTC (excluded by time-off).
      // 04:00 EDT = 08:00 UTC (excluded by activeBooking).
      // Remaining Sunday in 14-day window: 2026-03-15 -> 01:00, 02:00, 03:00 (cancelled), 04:00 EDT.
      await slotProvider.generateSlots(
        tutorId: tutorId,
        now: DateTime.utc(2026, 3, 8, 5, 30),
        days: 14,
      );

      expect(slotProvider.errorMessage, isNull);
      expect(slotProvider.slots.map((s) => s.startsAt).toList(), [
        DateTime.utc(2026, 3, 15, 5), // 01:00 EDT
        DateTime.utc(2026, 3, 15, 6), // 02:00 EDT
        DateTime.utc(
          2026,
          3,
          15,
          7,
        ), // 03:00 EDT (cancelled booking allows slot)
        DateTime.utc(2026, 3, 15, 8), // 04:00 EDT
      ]);
      expect(
        slotProvider.slots.every((s) => s.timeZoneId == 'America/New_York'),
        isTrue,
      );

      // Changing sessionMinutes to 30 affects future slots without changing activeBooking.
      await tutorRepo.saveTutorProfile(
        const TutorProfile(
          userId: tutorId,
          subjects: ['Mathematics'],
          biography: 'NY Tutor',
          sessionMinutes: 30,
          hourlyRate: 50,
          currency: 'USD',
        ),
      );

      await slotProvider.generateSlots(
        tutorId: tutorId,
        now: DateTime.utc(2026, 3, 8, 5, 30),
        days: 14,
      );
      expect(
        slotProvider.slots.every(
          (s) => s.duration == const Duration(minutes: 30),
        ),
        isTrue,
      );
      final persistedBooking = await bookingRepo.getBookingById('b-active');
      expect(persistedBooking!.sessionMinutes, 60);

      slotProvider.dispose();
    });
  });
}
