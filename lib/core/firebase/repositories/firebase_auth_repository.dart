import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/user_role.dart';
import '../firestore_collections.dart';
import '../firestore_model_converter.dart';
import 'firebase_repository_support.dart';

/// Firebase-backed [AuthRepository] using Firebase Authentication for
/// credentials and Cloud Firestore `/users/{uid}` for user role/profile data.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({required this._auth, required this._firestore});

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<AppUser?> getCurrentUser() {
    return runFirebaseOperation(() async {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser == null) {
        return null;
      }

      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid)
          .get();

      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }

      return FirestoreModelConverter.appUserFromFirestore(
        data,
        documentId: doc.id,
      );
    });
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw StateError('Invalid email or password.');
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw StateError('Unable to sign in.');
      }

      final doc = await _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid)
          .get();

      final data = doc.data();
      if (!doc.exists || data == null) {
        throw StateError('User profile was not found.');
      }

      return FirestoreModelConverter.appUserFromFirestore(
        data,
        documentId: doc.id,
      );
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    } on FirebaseException catch (error) {
      final message = error.message?.trim();
      throw StateError(
        message != null && message.isNotEmpty
            ? message
            : 'Unable to load user profile (${error.code}).',
      );
    }
  }

  @override
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedRole = role.trim().toLowerCase();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Name is required.');
    }

    if (!normalizedEmail.contains('@') || !normalizedEmail.contains('.')) {
      throw ArgumentError('Enter a valid email address.');
    }

    if (password.length < 6) {
      throw ArgumentError('Password must be at least 6 characters.');
    }

    final UserRole userRole = switch (normalizedRole) {
      'student' => UserRole.student,
      'tutor' => UserRole.tutor,
      _ => throw ArgumentError('Role must be student or tutor.'),
    };

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw StateError('Unable to create user account.');
      }

      final user = AppUser(
        id: firebaseUser.uid,
        name: normalizedName,
        email: normalizedEmail,
        role: userRole,
      );

      try {
        await _firestore
            .collection(FirestoreCollections.users)
            .doc(firebaseUser.uid)
            .set(
              FirestoreModelConverter.appUserToFirestore(
                user,
                includeCreatedAt: true,
              ),
            );
      } catch (error) {
        try {
          await _auth.signOut();
        } catch (_) {}
        if (error is FirebaseException) {
          final message = error.message?.trim();
          throw StateError(
            message != null && message.isNotEmpty
                ? message
                : 'Unable to save user profile (${error.code}).',
          );
        }
        rethrow;
      }

      try {
        await firebaseUser.updateDisplayName(normalizedName);
      } catch (_) {
        // Firestore profile is canonical; displayName sync is best-effort.
      }

      return user;
    } on FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error, isRegistration: true);
    }
  }

  @override
  Future<void> signOut() {
    return runFirebaseOperation(() => _auth.signOut());
  }
}
