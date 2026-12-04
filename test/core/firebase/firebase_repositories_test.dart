// ignore_for_file: subtype_of_sealed_class

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:tutortime/core/firebase/firestore_collections.dart';
import 'package:tutortime/core/firebase/repositories/firebase_auth_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_availability_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_booking_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_student_repository.dart';
import 'package:tutortime/core/firebase/repositories/firebase_tutor_repository.dart';
import 'package:tutortime/features/booking/domain/trusted_booking_gateway.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({required this.uid, required this.email});

  @override
  final String uid;

  @override
  final String email;

  String? _displayName;

  @override
  String? get displayName => _displayName;

  @override
  Future<void> updateDisplayName(String? displayName) async {
    _displayName = displayName;
  }
}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this.user);

  @override
  final User user;
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final Map<String, ({_FakeUser user, String password})> _accounts = {};
  _FakeUser? _currentUser;
  int _uidSequence = 1;
  FirebaseAuthException? nextAuthError;

  @override
  User? get currentUser => _currentUser;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = nextAuthError;
    if (error != null) {
      nextAuthError = null;
      throw error;
    }
    if (_accounts.containsKey(email)) {
      throw FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'Email already in use.',
      );
    }
    final user = _FakeUser(uid: 'firebase-uid-${_uidSequence++}', email: email);
    _accounts[email] = (user: user, password: password);
    _currentUser = user;
    return _FakeUserCredential(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final error = nextAuthError;
    if (error != null) {
      nextAuthError = null;
      throw error;
    }
    final record = _accounts[email];
    if (record == null || record.password != password) {
      throw FirebaseAuthException(
        code: 'invalid-credential',
        message: 'Invalid credentials.',
      );
    }
    _currentUser = record.user;
    return _FakeUserCredential(record.user);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}

class _InMemoryFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, Map<String, dynamic>>> collections = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  FirebaseException? nextError;
  void Function()? onBeforeTransactionCommit;
  int _autoId = 1;

  void notifyChanges() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  Map<String, Map<String, dynamic>> collectionData(String path) {
    return collections.putIfAbsent(path, () => {});
  }

  void throwIfConfigured() {
    final error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
  }

  String nextAutoId() => 'auto-${_autoId++}';

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(this, collectionPath);
  }

  @override
  WriteBatch batch() => _FakeWriteBatch(this);

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    throwIfConfigured();
    final tx = _FakeTransaction(this);
    final result = await transactionHandler(tx);
    onBeforeTransactionCommit?.call();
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
  String get path => _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final id = path ?? _store.nextAutoId();
    return _FakeDocumentReference(_store, _path, id);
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
    return _FakeQuery(_store, _path).where(
      field,
      isEqualTo: isEqualTo,
      isNotEqualTo: isNotEqualTo,
      isLessThan: isLessThan,
      isLessThanOrEqualTo: isLessThanOrEqualTo,
      isGreaterThan: isGreaterThan,
      isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
      arrayContains: arrayContains,
      arrayContainsAny: arrayContainsAny,
      whereIn: whereIn,
      whereNotIn: whereNotIn,
      isNull: isNull,
    );
  }

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    return _FakeQuery(
      _store,
      _path,
      orderByField: field is String ? field : null,
      orderByDocumentId: field == FieldPath.documentId,
      descending: descending,
    );
  }

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    return _FakeQuery(_store, _path, limitCount: limit);
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) {
    return _FakeQuery(_store, _path).get(options);
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    return _FakeQuery(_store, _path).snapshots();
  }
}

class _FakeQuery extends Fake implements Query<Map<String, dynamic>> {
  _FakeQuery(
    this._store,
    this._path, {
    this.filters = const [],
    this.limitCount,
    this.orderByField,
    this.orderByDocumentId = false,
    this.descending = false,
    this.startAfterDocId,
  });

  final _InMemoryFirestore _store;
  final String _path;
  final List<bool Function(String docId, Map<String, dynamic> data)> filters;
  final int? limitCount;
  final String? orderByField;
  final bool orderByDocumentId;
  final bool descending;
  final String? startAfterDocId;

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
    final addedFilters = <bool Function(String, Map<String, dynamic>)>[
      ...filters,
    ];
    final isDocId = field == FieldPath.documentId;
    final fieldName = field is String ? field : field.toString();

    int compareValues(Object? a, Object? b) {
      if (a is Timestamp && b is Timestamp) {
        return a.compareTo(b);
      }
      return Comparable.compare(
        a as Comparable<Object?>,
        b as Comparable<Object?>,
      );
    }

    if (isEqualTo != null) {
      addedFilters.add(
        (id, data) => (isDocId ? id : data[fieldName]) == isEqualTo,
      );
    }
    if (whereIn != null) {
      final allowed = whereIn.toSet();
      addedFilters.add(
        (id, data) => allowed.contains(isDocId ? id : data[fieldName]),
      );
    }
    if (isGreaterThanOrEqualTo != null) {
      addedFilters.add((id, data) {
        final v = data[fieldName];
        return v != null && compareValues(v, isGreaterThanOrEqualTo) >= 0;
      });
    }
    if (isLessThan != null) {
      addedFilters.add((id, data) {
        final v = data[fieldName];
        return v != null && compareValues(v, isLessThan) < 0;
      });
    }

    return _FakeQuery(
      _store,
      _path,
      filters: addedFilters,
      limitCount: limitCount,
      orderByField: orderByField,
      orderByDocumentId: orderByDocumentId,
      descending: descending,
      startAfterDocId: startAfterDocId,
    );
  }

  @override
  Query<Map<String, dynamic>> orderBy(Object field, {bool descending = false}) {
    return _FakeQuery(
      _store,
      _path,
      filters: filters,
      limitCount: limitCount,
      orderByField: field is String ? field : null,
      orderByDocumentId: field == FieldPath.documentId,
      descending: descending,
      startAfterDocId: startAfterDocId,
    );
  }

  @override
  Query<Map<String, dynamic>> startAfter(Iterable<Object?> values) {
    final cursor = values.isEmpty ? null : values.first as String?;
    return _FakeQuery(
      _store,
      _path,
      filters: filters,
      limitCount: limitCount,
      orderByField: orderByField,
      orderByDocumentId: orderByDocumentId,
      descending: descending,
      startAfterDocId: cursor,
    );
  }

  @override
  Query<Map<String, dynamic>> limit(int limit) {
    return _FakeQuery(
      _store,
      _path,
      filters: filters,
      limitCount: limit,
      orderByField: orderByField,
      orderByDocumentId: orderByDocumentId,
      descending: descending,
      startAfterDocId: startAfterDocId,
    );
  }

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    _store.throwIfConfigured();
    return _evaluateSnapshot();
  }

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) {
    late final StreamController<QuerySnapshot<Map<String, dynamic>>> controller;
    StreamSubscription<void>? changeSub;

    void emitCurrent() {
      if (controller.isClosed) return;
      try {
        _store.throwIfConfigured();
        controller.add(_evaluateSnapshot());
      } catch (error, stackTrace) {
        controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<QuerySnapshot<Map<String, dynamic>>>(
      onListen: () {
        scheduleMicrotask(emitCurrent);
        changeSub = _store._changes.stream.listen((_) => emitCurrent());
      },
      onCancel: () {
        final sub = changeSub;
        changeSub = null;
        return sub?.cancel();
      },
    );
    return controller.stream;
  }

  _FakeQuerySnapshot _evaluateSnapshot() {
    var entries = _store.collectionData(_path).entries.where((entry) {
      return filters.every((filter) => filter(entry.key, entry.value));
    }).toList();
    if (orderByDocumentId) {
      entries.sort((a, b) => a.key.compareTo(b.key));
      if (descending) {
        entries = entries.reversed.toList();
      }
    } else if (orderByField != null) {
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
    if (startAfterDocId != null) {
      entries = entries
          .where((entry) => entry.key.compareTo(startAfterDocId!) > 0)
          .toList();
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
  String get path => '$_collectionPath/$id';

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
    _store.throwIfConfigured();
    final data = _store.collectionData(_collectionPath)[id];
    return _FakeDocumentSnapshot(
      id,
      data == null ? null : Map<String, dynamic>.from(data),
    );
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    _store.throwIfConfigured();
    applySet(data, options);
    _store.notifyChanges();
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

  @override
  Future<void> delete() async {
    _store.throwIfConfigured();
    _store.collectionData(_collectionPath).remove(id);
    _store.notifyChanges();
  }
}

class _FakeWriteBatch extends Fake implements WriteBatch {
  _FakeWriteBatch(this._store);

  final _InMemoryFirestore _store;
  final List<void Function()> _operations = [];

  @override
  void set<T>(DocumentReference<T> document, T data, [SetOptions? options]) {
    final ref = document as _FakeDocumentReference;
    final map = Map<String, dynamic>.from(data as Map);
    _operations.add(() => ref.applySet(map, options));
  }

  @override
  void delete(DocumentReference<Object?> document) {
    final ref = document as _FakeDocumentReference;
    _operations.add(
      () => _store.collectionData(ref._collectionPath).remove(ref.id),
    );
  }

  @override
  Future<void> commit() async {
    _store.throwIfConfigured();
    for (final operation in _operations) {
      operation();
    }
    _store.notifyChanges();
  }
}

class _FakeTransaction extends Fake implements Transaction {
  _FakeTransaction(this._store);

  final _InMemoryFirestore _store;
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
    _store.notifyChanges();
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
  group('FirebaseAuthRepository', () {
    late _FakeFirebaseAuth auth;
    late _InMemoryFirestore firestore;
    late FirebaseAuthRepository repository;

    setUp(() {
      auth = _FakeFirebaseAuth();
      firestore = _InMemoryFirestore();
      repository = FirebaseAuthRepository(auth: auth, firestore: firestore);
    });

    test(
      'registers user in Auth and /users/{uid} without storing password',
      () async {
        final user = await repository.register(
          name: '  Ayesha Rahman ',
          email: ' AYESHA@EXAMPLE.COM ',
          password: 'password123',
          role: ' STUDENT ',
        );

        expect(user.id, 'firebase-uid-1');
        expect(user.name, 'Ayesha Rahman');
        expect(user.email, 'ayesha@example.com');
        expect(user.role, UserRole.student);

        final stored = firestore.collectionData(
          FirestoreCollections.users,
        )[user.id]!;
        expect(stored['name'], 'Ayesha Rahman');
        expect(stored['role'], 'student');
        expect(stored.containsKey('password'), isFalse);
        expect((await repository.getCurrentUser())?.id, user.id);
      },
    );

    test(
      'validates inputs and maps Auth errors to domain exceptions',
      () async {
        await expectLater(
          repository.register(
            name: ' ',
            email: 'a@b.com',
            password: 'password123',
            role: 'student',
          ),
          throwsArgumentError,
        );
        await expectLater(
          repository.register(
            name: 'Ayesha',
            email: 'bad-email',
            password: 'password123',
            role: 'student',
          ),
          throwsArgumentError,
        );
        await expectLater(
          repository.register(
            name: 'Ayesha',
            email: 'a@b.com',
            password: '123',
            role: 'student',
          ),
          throwsArgumentError,
        );
        await expectLater(
          repository.register(
            name: 'Ayesha',
            email: 'a@b.com',
            password: 'password123',
            role: 'admin',
          ),
          throwsArgumentError,
        );

        await repository.register(
          name: 'Ayesha',
          email: 'ayesha@example.com',
          password: 'password123',
          role: 'student',
        );
        await repository.signOut();

        await expectLater(
          repository.register(
            name: 'Duplicate',
            email: 'ayesha@example.com',
            password: 'password123',
            role: 'tutor',
          ),
          throwsStateError,
        );
        await expectLater(
          repository.signIn(email: 'ayesha@example.com', password: 'wrong'),
          throwsStateError,
        );

        final signedIn = await repository.signIn(
          email: ' AYESHA@EXAMPLE.COM ',
          password: 'password123',
        );
        expect(signedIn.role, UserRole.student);
      },
    );

    test('returns null from getCurrentUser if /users doc is missing and wraps FirebaseException', () async {
      await repository.register(
        name: 'Ayesha',
        email: 'ayesha@example.com',
        password: 'password123',
        role: 'student',
      );
      firestore.collectionData(FirestoreCollections.users).clear();
      expect(await repository.getCurrentUser(), isNull);

      firestore.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
        message: 'Offline',
      );
      await expectLater(repository.getCurrentUser(), throwsStateError);
    });
  });

  group('FirebaseStudentRepository', () {
    late _InMemoryFirestore firestore;
    late FirebaseStudentRepository repository;

    setUp(() {
      firestore = _InMemoryFirestore();
      repository = FirebaseStudentRepository(firestore: firestore);
    });

    test('saves, normalizes, and fetches StudentProfile', () async {
      expect(await repository.getStudentProfileByUserId('missing'), isNull);
      expect(await repository.getStudentProfileByUserId('   '), isNull);

      await repository.saveStudentProfile(
        StudentProfile(
          userId: 'student-1',
          educationLevel: '  Undergraduate  ',
          learningGoals: const ['  Flutter ', 'Dart'],
        ),
      );

      final loaded = await repository.getStudentProfileByUserId('student-1');
      expect(loaded, isNotNull);
      expect(loaded!.educationLevel, 'Undergraduate');
      expect(loaded.learningGoals, ['Flutter', 'Dart']);
      expect(() => loaded.learningGoals.add('Extra'), throwsUnsupportedError);
    });

    test('validates StudentProfile before writing', () async {
      await expectLater(
        repository.saveStudentProfile(
          const StudentProfile(
            userId: 'student-1',
            educationLevel: '',
            learningGoals: ['Flutter'],
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('FirebaseTutorRepository', () {
    late _InMemoryFirestore firestore;
    late FirebaseTutorRepository repository;

    setUp(() {
      firestore = _InMemoryFirestore();
      repository = FirebaseTutorRepository(firestore: firestore, queryLimit: 2);
    });

    test('saves, fetches by id, and bounds getAllTutors', () async {
      expect(await repository.getTutorById('missing'), isNull);

      for (var i = 1; i <= 3; i++) {
        await repository.saveTutorProfile(
          TutorProfile(
            userId: 'tutor-$i',
            subjects: const [' Math ', 'Physics'],
            biography: '  Tutor bio $i  ',
            sessionMinutes: 60,
            hourlyRate: 500 + i * 50,
            currency: ' bdt ',
          ),
        );
      }

      final tutor1 = await repository.getTutorById('tutor-1');
      expect(tutor1, isNotNull);
      expect(tutor1!.subjects, ['Math', 'Physics']);
      expect(tutor1.biography, 'Tutor bio 1');
      expect(tutor1.currency, 'BDT');

      final bounded = await repository.getAllTutors();
      expect(bounded, hasLength(2));
      expect(() => bounded.clear(), throwsUnsupportedError);
      expect(
        firestore.collectionData(FirestoreCollections.tutors).keys,
        containsAll(['tutor-1', 'tutor-2', 'tutor-3']),
      );
    });

    test('rejects sessionMinutes values other than 30 or 60', () async {
      await expectLater(
        repository.saveTutorProfile(
          const TutorProfile(
            userId: 'tutor-1',
            subjects: ['Math'],
            biography: 'Bio',
            sessionMinutes: 45,
            hourlyRate: 500,
            currency: 'BDT',
          ),
        ),
        throwsArgumentError,
      );
    });

    test('paginates tutors with getTutorsPage and resolves users via getTutorUsersByIds', () async {
      for (var i = 1; i <= 5; i++) {
        await repository.saveTutorProfile(
          TutorProfile(
            userId: 'tutor-$i',
            subjects: const ['Math'],
            biography: 'Bio $i',
            sessionMinutes: 60,
            hourlyRate: 500,
            currency: 'BDT',
          ),
        );
      }

      final page1 = await repository.getTutorsPage(limit: 2);
      expect(page1.tutors.map((t) => t.userId), ['tutor-1', 'tutor-2']);
      expect(page1.hasMore, isTrue);
      expect(page1.nextCursor, 'tutor-2');

      final page2 = await repository.getTutorsPage(
        limit: 2,
        startAfterTutorId: page1.nextCursor,
      );
      expect(page2.tutors.map((t) => t.userId), ['tutor-3', 'tutor-4']);
      expect(page2.hasMore, isTrue);

      final page3 = await repository.getTutorsPage(
        limit: 2,
        startAfterTutorId: page2.nextCursor,
      );
      expect(page3.tutors.map((t) => t.userId), ['tutor-5']);
      expect(page3.hasMore, isFalse);

      firestore.collectionData(FirestoreCollections.users)['tutor-1'] = {
        'id': 'tutor-1',
        'name': 'Tutor One',
        'email': 't1@example.com',
        'role': 'tutor',
      };
      firestore.collectionData(FirestoreCollections.users)['tutor-2'] = {
        'id': 'tutor-2',
        'role': 'invalid-role',
      };

      final resolved = await repository.getTutorUsersByIds([
        'tutor-1',
        'tutor-2',
        'tutor-missing',
      ]);
      expect(resolved.keys, ['tutor-1']);
      expect(resolved['tutor-1']!.name, 'Tutor One');
    });
  });

  group('FirebaseAvailabilityRepository', () {
    late _InMemoryFirestore firestore;
    late FirebaseAvailabilityRepository repository;

    setUp(() {
      firestore = _InMemoryFirestore();
      repository = FirebaseAvailabilityRepository(firestore: firestore);
    });

    test('persists weekly availability deterministically and enforces immutability', () async {
      final monday = WeeklyAvailability(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.monday,
        intervals: const [
          AvailabilityInterval(startMinute: 540, endMinute: 720),
        ],
        timeZoneId: 'Asia/Dhaka',
      );
      await repository.saveWeeklyAvailability(monday);

      final updatedMonday = WeeklyAvailability(
        tutorId: 'tutor-1',
        dayOfWeek: DateTime.monday,
        intervals: const [
          AvailabilityInterval(startMinute: 600, endMinute: 780),
        ],
        timeZoneId: 'Asia/Dhaka',
      );
      await repository.saveWeeklyAvailability(updatedMonday);

      final result = await repository.getWeeklyAvailability('tutor-1');
      expect(result, hasLength(1));
      expect(result.first.intervals.first.startMinute, 600);
      expect(() => result.clear(), throwsUnsupportedError);
      expect(
        () => result.first.intervals.add(
          const AvailabilityInterval(startMinute: 800, endMinute: 900),
        ),
        throwsUnsupportedError,
      );
    });

    test('saves, lists, and deletes time-off records', () async {
      await repository.saveTimeOff(
        TimeOff(
          id: 'to-1',
          tutorId: 'tutor-1',
          startAt: DateTime.utc(2027, 1, 10),
          endAt: DateTime.utc(2027, 1, 11),
          reason: '  Personal leave  ',
        ),
      );

      final list = await repository.getTimeOffs('tutor-1');
      expect(list, hasLength(1));
      expect(list.first.reason, 'Personal leave');
      expect(() => list.clear(), throwsUnsupportedError);

      await repository.deleteTimeOff('to-1');
      expect(await repository.getTimeOffs('tutor-1'), isEmpty);
    });
  });

  group('FirebaseBookingRepository', () {
    late _InMemoryFirestore firestore;
    late FirebaseBookingRepository repository;

    final booking1 = Booking(
      id: 'tutor-1_100',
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

    final createdEvent = BookingEvent(
      id: 'event-1',
      bookingId: booking1.id,
      actorId: 'student-1',
      eventType: BookingEventType.bookingCreated,
      occurredAt: DateTime.utc(2027, 1, 1, 8),
    );

    setUp(() {
      firestore = _InMemoryFirestore();
      repository = FirebaseBookingRepository(firestore: firestore);
    });

    test(
      'commits bookings and events atomically and preserves booking history',
      () async {
        await repository.saveChanges(
          bookings: [booking1],
          events: [createdEvent],
        );

        final loaded = await repository.getBookingById(booking1.id);
        expect(loaded, isNotNull);
        expect(loaded!.status, BookingStatus.upcoming);

        final cancelled = booking1.copyWith(status: BookingStatus.cancelled);
        final cancelEvent = BookingEvent(
          id: 'event-2',
          bookingId: booking1.id,
          actorId: 'student-1',
          eventType: BookingEventType.bookingCancelled,
          occurredAt: DateTime.utc(2027, 1, 2, 8),
          reason: 'Schedule change',
        );
        await repository.saveChanges(
          bookings: [cancelled],
          events: [cancelEvent],
        );

        final history = await repository.getBookingHistory(booking1.id);
        expect(history, hasLength(2));
        expect(history.first.status, BookingStatus.upcoming);
        expect(history.last.status, BookingStatus.cancelled);

        final studentBookings = await repository.getBookingsForStudent(
          'student-1',
        );
        final tutorBookings = await repository.getBookingsForTutor('tutor-1');
        final events = await repository.getBookingEvents(booking1.id);
        expect(studentBookings, hasLength(1));
        expect(tutorBookings, hasLength(1));
        expect(events, hasLength(2));
        expect(() => studentBookings.clear(), throwsUnsupportedError);
        expect(() => events.clear(), throwsUnsupportedError);
      },
    );

    test(
      'validates entire batch before committing and wraps Firestore errors',
      () async {
        await expectLater(
          repository.saveChanges(
            bookings: [booking1],
            events: [
              BookingEvent(
                id: ' ',
                bookingId: booking1.id,
                actorId: 'student-1',
                eventType: BookingEventType.bookingCreated,
                occurredAt: DateTime.utc(2027, 1, 1),
              ),
            ],
          ),
          throwsArgumentError,
        );
        expect(await repository.getBookingById(booking1.id), isNull);

        firestore.nextError = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Denied',
        );
        await expectLater(
          repository.saveChanges(bookings: [booking1], events: [createdEvent]),
          throwsStateError,
        );
      },
    );

    test(
      'throws BookingConflictException when saving an upcoming booking for an already occupied slot',
      () async {
        firestore.nextError = null;
        await repository.saveChanges(
          bookings: [booking1],
          events: [createdEvent],
        );

        final conflicting = Booking(
          id: booking1.id,
          studentId: 'student-2',
          tutorId: booking1.tutorId,
          subject: booking1.subject,
          startAt: booking1.startAt,
          endAt: booking1.endAt,
          sessionMinutes: booking1.sessionMinutes,
          tutorNameSnapshot: booking1.tutorNameSnapshot,
          hourlyRateSnapshot: booking1.hourlyRateSnapshot,
          currencySnapshot: booking1.currencySnapshot,
          status: BookingStatus.upcoming,
        );

        await expectLater(
          repository.saveChanges(
            bookings: [conflicting],
            events: [createdEvent],
          ),
          throwsA(
            isA<BookingConflictException>().having(
              (e) => e.message,
              'message',
              'Just booked, pick another',
            ),
          ),
        );
      },
    );

    test('streams ordered bounded student bookings and normalizes offline stream errors', () async {
      final otherStudentBooking = Booking(
        id: 'booking-other',
        studentId: 'student-2',
        tutorId: booking1.tutorId,
        subject: booking1.subject,
        startAt: DateTime.utc(2027, 1, 8, 9),
        endAt: DateTime.utc(2027, 1, 8, 10),
        sessionMinutes: booking1.sessionMinutes,
        tutorNameSnapshot: booking1.tutorNameSnapshot,
        hourlyRateSnapshot: booking1.hourlyRateSnapshot,
        currencySnapshot: booking1.currencySnapshot,
        status: BookingStatus.upcoming,
      );
      final laterBooking = Booking(
        id: 'booking-later',
        studentId: booking1.studentId,
        tutorId: booking1.tutorId,
        subject: booking1.subject,
        startAt: DateTime.utc(2027, 1, 10, 9),
        endAt: DateTime.utc(2027, 1, 10, 10),
        sessionMinutes: booking1.sessionMinutes,
        tutorNameSnapshot: booking1.tutorNameSnapshot,
        hourlyRateSnapshot: booking1.hourlyRateSnapshot,
        currencySnapshot: booking1.currencySnapshot,
        status: BookingStatus.upcoming,
      );

      await repository.saveChanges(
        bookings: [booking1, otherStudentBooking],
        events: [createdEvent],
      );

      final emitted = <List<Booking>>[];
      final sub = repository
          .watchBookingsForStudent('student-1', limit: 2)
          .listen(emitted.add);

      await Future<void>.delayed(Duration.zero);
      expect(emitted, hasLength(1));
      expect(emitted.last.map((b) => b.id), [booking1.id]);

      await repository.saveChanges(bookings: [laterBooking], events: const []);
      await Future<void>.delayed(Duration.zero);
      expect(emitted.last.map((b) => b.id), ['booking-later', booking1.id]);

      await sub.cancel();

      firestore.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
        message: 'Service unavailable',
      );
      await expectLater(
        repository.watchBookingsForStudent('student-1'),
        emitsError(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('offline'),
          ),
        ),
      );
    });

    test('streams range-bounded tutor bookings and resolves student user names with Unknown user fallback', () async {
      await firestore
          .collection(FirestoreCollections.users)
          .doc('student-1')
          .set({'id': 'student-1', 'name': 'Amina Rahman', 'role': 'student'});
      await firestore
          .collection(FirestoreCollections.users)
          .doc('student-blank')
          .set({'id': 'student-blank', 'name': '   ', 'role': 'student'});

      final inRangeFirst = Booking(
        id: 't-in-1',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Flutter',
        startAt: DateTime.utc(2027, 1, 5, 9),
        endAt: DateTime.utc(2027, 1, 5, 10),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Dr. Tutor',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
        note: 'Need help with Provider',
      );
      final outOfRangeBooking = Booking(
        id: 't-out',
        studentId: 'student-1',
        tutorId: 'tutor-1',
        subject: 'Math',
        startAt: DateTime.utc(2027, 1, 15, 9),
        endAt: DateTime.utc(2027, 1, 15, 10),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Dr. Tutor',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );
      final otherTutorBooking = Booking(
        id: 't-other-tutor',
        studentId: 'student-1',
        tutorId: 'tutor-2',
        subject: 'Physics',
        startAt: DateTime.utc(2027, 1, 5, 11),
        endAt: DateTime.utc(2027, 1, 5, 12),
        sessionMinutes: 60,
        tutorNameSnapshot: 'Other Tutor',
        hourlyRateSnapshot: 800,
        currencySnapshot: 'BDT',
        status: BookingStatus.upcoming,
      );

      await repository.saveChanges(
        bookings: [inRangeFirst, outOfRangeBooking, otherTutorBooking],
        events: const [],
      );

      final names = await repository.getUserNamesByIds([
        'student-1',
        'student-blank',
        'student-missing',
      ]);
      expect(names, {
        'student-1': 'Amina Rahman',
        'student-blank': 'Unknown user',
        'student-missing': 'Unknown user',
      });

      final emitted = <List<Booking>>[];
      final sub = repository
          .watchBookingsForTutor(
            'tutor-1',
            rangeStartUtc: DateTime.utc(2027, 1, 5),
            rangeEndUtc: DateTime.utc(2027, 1, 6),
          )
          .listen(emitted.add);

      await Future<void>.delayed(Duration.zero);
      expect(emitted.last.map((b) => b.id), ['t-in-1']);
      expect(emitted.last.single.note, 'Need help with Provider');

      await sub.cancel();
    });

    test('persists booked_slots mirror and falls back on permission-denied booking reads', () async {
      await repository.saveChanges(
        bookings: [booking1],
        events: [createdEvent],
      );

      final slotMirrors = firestore.collectionData(
        FirestoreCollections.bookedSlots,
      );
      expect(slotMirrors.containsKey(booking1.id), isTrue);
      expect(slotMirrors[booking1.id]?['status'], 'upcoming');
      expect(slotMirrors[booking1.id]?.containsKey('studentId'), isFalse);

      firestore.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Simulated participant restriction on /bookings',
      );
      final slotOnlyList = await repository.getBookingsForTutor('tutor-1');
      expect(slotOnlyList, hasLength(1));
      expect(slotOnlyList.single.startAt, booking1.startAt.toUtc());
      expect(slotOnlyList.single.status, BookingStatus.upcoming);

      firestore.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Simulated participant restriction on /bookings',
      );
      final slotOnlyDoc = await repository.getBookingById(booking1.id);
      expect(slotOnlyDoc, isNotNull);
      expect(slotOnlyDoc?.startAt, booking1.startAt.toUtc());
    });

    test(
      'getBookedSlotsForTutor and getBookedSlotById read /booked_slots directly without querying /bookings',
      () async {
        await repository.saveChanges(
          bookings: [booking1],
          events: [createdEvent],
        );

        // Remove the /bookings document so any read against /bookings would
        // return empty/null, proving these methods read /booked_slots directly.
        firestore.collectionData(FirestoreCollections.bookings).clear();

        final slots = await repository.getBookedSlotsForTutor('tutor-1');
        expect(slots, hasLength(1));
        expect(slots.single.id, booking1.id);
        expect(slots.single.startAt, booking1.startAt.toUtc());
        expect(slots.single.status, BookingStatus.upcoming);

        final slotDoc = await repository.getBookedSlotById(booking1.id);
        expect(slotDoc, isNotNull);
        expect(slotDoc?.startAt, booking1.startAt.toUtc());

        final missingSlot = await repository.getBookedSlotById(
          'tutor-1_9999999999999999',
        );
        expect(missingSlot, isNull);
      },
    );

    test(
      'maps concurrent transaction permission-denied to BookingConflictException when booked_slots confirms slot is occupied',
      () async {
        // Simulate Student A committing just before Student B's transaction
        // commits, causing Student B's commit to fail with permission-denied.
        firestore.onBeforeTransactionCommit = () {
          firestore.collectionData(FirestoreCollections.bookedSlots)[booking1.id] = {
            'id': booking1.id,
            'tutorId': booking1.tutorId,
            'startAt': Timestamp.fromDate(booking1.startAt.toUtc()),
            'endAt': Timestamp.fromDate(booking1.endAt.toUtc()),
            'status': 'upcoming',
            'updatedAt': Timestamp.now(),
          };
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'Missing or insufficient permissions.',
          );
        };

        final competingBooking = Booking(
          id: booking1.id,
          studentId: 'student-2',
          tutorId: booking1.tutorId,
          subject: booking1.subject,
          startAt: booking1.startAt,
          endAt: booking1.endAt,
          sessionMinutes: booking1.sessionMinutes,
          tutorNameSnapshot: booking1.tutorNameSnapshot,
          hourlyRateSnapshot: booking1.hourlyRateSnapshot,
          currencySnapshot: booking1.currencySnapshot,
          status: BookingStatus.upcoming,
        );

        await expectLater(
          repository.saveChanges(
            bookings: [competingBooking],
            events: [createdEvent],
          ),
          throwsA(
            isA<BookingConflictException>().having(
              (e) => e.message,
              'message',
              'Just booked, pick another',
            ),
          ),
        );
      },
    );

    test(
      'preserves StateError for genuine permission-denied when slot is not occupied',
      () async {
        firestore.onBeforeTransactionCommit = () {
          throw FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'Caller is not authorized.',
          );
        };

        await expectLater(
          repository.saveChanges(
            bookings: [booking1],
            events: [createdEvent],
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              'Caller is not authorized.',
            ),
          ),
        );
      },
    );
  });
}
