import '../app_user.dart';

abstract interface class AuthRepository {
  Future<AppUser?> getCurrentUser();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String role,
  });

  Future<void> signOut();
}
