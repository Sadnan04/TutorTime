import '../../domain/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/user_role.dart';

class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({
    Iterable<AppUser> initialUsers = const [],
    String defaultPassword = 'password123',
  }) {
    for (final user in initialUsers) {
      _users[user.email.trim().toLowerCase()] = _LocalCredential(
        user: user,
        password: defaultPassword,
      );
    }
  }

  final Map<String, _LocalCredential> _users = {};
  AppUser? _currentUser;
  int _nextUserId = 1;

  List<AppUser> get users =>
      List.unmodifiable(_users.values.map((credential) => credential.user));

  AppUser? findUserById(String userId) {
    for (final credential in _users.values) {
      if (credential.user.id == userId) {
        return credential.user;
      }
    }
    return null;
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    return _currentUser;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final credential = _users[normalizedEmail];

    if (credential == null || credential.password != password) {
      throw StateError('Invalid email or password.');
    }

    _currentUser = credential.user;
    return _currentUser!;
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

    if (_users.containsKey(normalizedEmail)) {
      throw StateError('An account with this email already exists.');
    }

    final UserRole userRole;

    switch (normalizedRole) {
      case 'student':
        userRole = UserRole.student;
      case 'tutor':
        userRole = UserRole.tutor;
      default:
        throw ArgumentError('Role must be student or tutor.');
    }

    final user = AppUser(
      id: 'local-user-${_nextUserId++}',
      name: normalizedName,
      email: normalizedEmail,
      role: userRole,
    );

    _users[normalizedEmail] = _LocalCredential(user: user, password: password);

    _currentUser = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}

class _LocalCredential {
  const _LocalCredential({required this.user, required this.password});

  final AppUser user;
  final String password;
}
