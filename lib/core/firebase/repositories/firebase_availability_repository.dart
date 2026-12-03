import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/availability_interval.dart';
import '../../domain/repositories/availability_repository.dart';
import '../../domain/time_off.dart';
import '../../domain/validators/weekly_availability_validator.dart';
import '../../domain/weekly_availability.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [AvailabilityRepository] storing weekly availability under
/// `/weekly_availability/{tutorId_dayOfWeek}` and time-off records under
/// `/time_offs/{timeOffId}`.
class FirebaseAvailabilityRepository implements AvailabilityRepository {
  FirebaseAvailabilityRepository({
    required this._firestore,
    this.queryLimit = 30,
  });

  final FirebaseFirestore _firestore;
  final int queryLimit;

  @override
  Future<List<WeeklyAvailability>> getWeeklyAvailability(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return const <WeeklyAvailability>[];
      }

      final snapshot = await _firestore
          .collection(FirestoreCollections.weeklyAvailability)
          .where('tutorId', isEqualTo: trimmedId)
          .limit(queryLimit)
          .get();

      final results = snapshot.docs
          .map(
            (doc) => FirestoreModelConverter.weeklyAvailabilityFromFirestore(
              doc.data(),
            ),
          )
          .toList();

      return List<WeeklyAvailability>.unmodifiable(results);
    });
  }

  @override
  Future<void> saveWeeklyAvailability(WeeklyAvailability availability) {
    return runFirebaseOperation(() async {
      WeeklyAvailabilityValidator.validate(availability);

      final safeAvailability = WeeklyAvailability(
        tutorId: availability.tutorId.trim(),
        dayOfWeek: availability.dayOfWeek,
        intervals: List<AvailabilityInterval>.unmodifiable(
          availability.intervals,
        ),
        timeZoneId: availability.timeZoneId.trim(),
      );

      final docId = '${safeAvailability.tutorId}_${safeAvailability.dayOfWeek}';

      await _firestore
          .collection(FirestoreCollections.weeklyAvailability)
          .doc(docId)
          .set(
            FirestoreModelConverter.weeklyAvailabilityToFirestore(
              safeAvailability,
            ),
          );
    });
  }

  @override
  Future<List<TimeOff>> getTimeOffs(String tutorId) {
    return runFirebaseOperation(() async {
      final trimmedId = tutorId.trim();
      if (trimmedId.isEmpty) {
        return const <TimeOff>[];
      }

      final snapshot = await _firestore
          .collection(FirestoreCollections.timeOffs)
          .where('tutorId', isEqualTo: trimmedId)
          .limit(queryLimit)
          .get();

      final results = snapshot.docs
          .map(
            (doc) => FirestoreModelConverter.timeOffFromFirestore(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .toList();

      return List<TimeOff>.unmodifiable(results);
    });
  }

  @override
  Future<void> saveTimeOff(TimeOff timeOff) {
    return runFirebaseOperation(() async {
      final trimmedId = timeOff.id.trim();
      final trimmedTutorId = timeOff.tutorId.trim();
      if (trimmedId.isEmpty) {
        throw ArgumentError('Time-off ID is required.');
      }
      if (trimmedTutorId.isEmpty) {
        throw ArgumentError('Tutor ID is required.');
      }

      final safeTimeOff = TimeOff(
        id: trimmedId,
        tutorId: trimmedTutorId,
        startAt: timeOff.startAt.toUtc(),
        endAt: timeOff.endAt.toUtc(),
        reason: timeOff.reason?.trim(),
      );

      await _firestore
          .collection(FirestoreCollections.timeOffs)
          .doc(safeTimeOff.id)
          .set(FirestoreModelConverter.timeOffToFirestore(safeTimeOff));
    });
  }

  @override
  Future<void> deleteTimeOff(String timeOffId) {
    return runFirebaseOperation(() async {
      final trimmedId = timeOffId.trim();
      if (trimmedId.isEmpty) {
        return;
      }

      await _firestore
          .collection(FirestoreCollections.timeOffs)
          .doc(trimmedId)
          .delete();
    });
  }
}
