import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/app_user.dart';
import '../../domain/repositories/tutor_repository.dart';
import '../../domain/tutor_profile.dart';
import '../../domain/validators/tutor_profile_validator.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [PaginatedTutorRepository] storing tutor profiles under
/// `/tutors/{tutorId}`.
class FirebaseTutorRepository implements PaginatedTutorRepository {
  FirebaseTutorRepository({required this._firestore, this.queryLimit = 30});

  final FirebaseFirestore _firestore;
  final int queryLimit;

  @override
  Future<List<TutorProfile>> getAllTutors() {
    return runFirebaseOperation(() async {
      final page = await getTutorsPage(limit: queryLimit);
      return page.tutors;
    });
  }

  @override
  Future<TutorPage> getTutorsPage({int limit = 30, String? startAfterTutorId}) {
    return runFirebaseOperation(() async {
      if (limit <= 0) {
        throw ArgumentError.value(limit, 'limit', 'Limit must be positive.');
      }

      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestoreCollections.tutors)
          .orderBy(FieldPath.documentId);

      final cursor = startAfterTutorId?.trim();
      if (cursor != null && cursor.isNotEmpty) {
        query = query.startAfter([cursor]);
      }

      final snapshot = await query.limit(limit + 1).get();
      final docs = snapshot.docs;
      final hasMore = docs.length > limit;
      final pageDocs = hasMore ? docs.sublist(0, limit) : docs;

      final profiles = pageDocs
          .map(
            (doc) => FirestoreModelConverter.tutorProfileFromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();

      return TutorPage(
        tutors: List<TutorProfile>.unmodifiable(profiles),
        hasMore: hasMore,
        nextCursor: hasMore && pageDocs.isNotEmpty ? pageDocs.last.id : null,
      );
    });
  }

  /// Fetches user identity records for the given [userIds] from `/users/{uid}`.
  ///
  /// Missing or malformed user documents are omitted so callers can display
  /// `"Unknown user"` rather than failing the entire discovery list.
  Future<Map<String, AppUser>> getTutorUsersByIds(Iterable<String> userIds) {
    return runFirebaseOperation(() async {
      final uniqueIds = userIds
          .map((id) => id.trim())
          .where((id) => id.isNotEmpty)
          .toSet();
      if (uniqueIds.isEmpty) {
        return const <String, AppUser>{};
      }

      final snapshots = await Future.wait(
        uniqueIds.map((id) async {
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

      final result = <String, AppUser>{};
      for (final doc in snapshots) {
        if (doc == null) continue;
        final data = doc.data();
        if (!doc.exists || data == null) continue;
        try {
          result[doc.id] = FirestoreModelConverter.appUserFromFirestore(
            data,
            documentId: doc.id,
          );
        } on FormatException {
          // Skip malformed user docs so tutor discovery falls back safely.
        }
      }
      return Map<String, AppUser>.unmodifiable(result);
    });
  }

  @override
  Future<TutorProfile?> getTutorById(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return null;
      }

      final doc = await _firestore
          .collection(FirestoreCollections.tutors)
          .doc(trimmedId)
          .get();

      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }

      return FirestoreModelConverter.tutorProfileFromFirestore(
        data,
        documentId: doc.id,
      );
    });
  }

  @override
  Future<void> saveTutorProfile(TutorProfile profile) {
    return runFirebaseOperation(() async {
      TutorProfileValidator.validate(profile);

      if (profile.sessionMinutes != 30 && profile.sessionMinutes != 60) {
        throw ArgumentError('Session duration must be 30 or 60 minutes.');
      }

      final safeProfile = TutorProfile(
        userId: profile.userId.trim(),
        subjects: List.unmodifiable(
          profile.subjects.map((subject) => subject.trim()),
        ),
        biography: profile.biography.trim(),
        sessionMinutes: profile.sessionMinutes,
        hourlyRate: profile.hourlyRate,
        currency: profile.currency.trim().toUpperCase(),
      );

      await _firestore
          .collection(FirestoreCollections.tutors)
          .doc(safeProfile.userId)
          .set(
            FirestoreModelConverter.tutorProfileToFirestore(safeProfile),
            SetOptions(merge: true),
          );
    });
  }
}
