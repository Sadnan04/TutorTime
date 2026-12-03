import 'package:firebase_auth/firebase_auth.dart';

/// Shared error normalization helpers for Firebase repository adapters.
Future<T> runFirebaseOperation<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on ArgumentError {
    rethrow;
  } on StateError {
    rethrow;
  } on FormatException {
    rethrow;
  } on FirebaseAuthException catch (error) {
    throw mapFirebaseAuthException(error);
  } on FirebaseException catch (error) {
    final message = error.message?.trim();
    throw StateError(
      message != null && message.isNotEmpty
          ? message
          : 'Firebase operation failed (${error.code}).',
    );
  }
}

/// Maps [FirebaseAuthException] codes into domain errors without exposing
/// Firebase SDK exception types to callers.
Error mapFirebaseAuthException(
  FirebaseAuthException error, {
  bool isRegistration = false,
}) {
  switch (error.code) {
    case 'invalid-email':
      return isRegistration
          ? ArgumentError('Enter a valid email address.')
          : StateError('Invalid email or password.');
    case 'weak-password':
      return ArgumentError('Password must be at least 6 characters.');
    case 'email-already-in-use':
      return StateError('An account with this email already exists.');
    case 'invalid-credential':
    case 'user-not-found':
    case 'wrong-password':
      return StateError('Invalid email or password.');
    case 'user-disabled':
      return StateError('This account has been disabled.');
    default:
      final message = error.message?.trim();
      return StateError(
        message != null && message.isNotEmpty
            ? message
            : 'Authentication failed (${error.code}).',
      );
  }
}
