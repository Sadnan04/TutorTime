import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/repositories/student_repository.dart';
import '../../domain/student_profile.dart';
import '../../domain/validators/student_profile_validator.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [StudentRepository] storing student profiles under
/// `/students/{userId}`.
class FirebaseStudentRepository implements StudentRepository {
  FirebaseStudentRepository({required this._firestore});

  final FirebaseFirestore _firestore;

  @override
  Future<StudentProfile?> getStudentProfileByUserId(String userId) {
    return runFirebaseOperation(() async {
      final trimmedId = userId.trim();
      if (trimmedId.isEmpty) {
        return null;
      }

      final doc = await _firestore
          .collection(FirestoreCollections.students)
          .doc(trimmedId)
          .get();

      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }

      return FirestoreModelConverter.studentProfileFromFirestore(
        data,
        documentId: doc.id,
      );
    });
  }

  @override
  Future<void> saveStudentProfile(StudentProfile profile) {
    return runFirebaseOperation(() async {
      StudentProfileValidator.validate(profile);

      final safeProfile = StudentProfile(
        userId: profile.userId.trim(),
        educationLevel: profile.educationLevel.trim(),
        learningGoals: List.unmodifiable(
          profile.learningGoals.map((goal) => goal.trim()),
        ),
      );

      await _firestore
          .collection(FirestoreCollections.students)
          .doc(safeProfile.userId)
          .set(
            FirestoreModelConverter.studentProfileToFirestore(safeProfile),
            SetOptions(merge: true),
          );
    });
  }
}
