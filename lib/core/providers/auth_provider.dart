import 'package:flutter/foundation.dart';

import '../domain/app_user.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/repositories/student_repository.dart';
import '../domain/repositories/tutor_repository.dart';
import '../domain/student_profile.dart';
import '../domain/tutor_profile.dart';
import '../domain/user_role.dart';

class AuthProvider extends ChangeNotifier {
  factory AuthProvider({
    required AuthRepository authRepository,
    required StudentRepository studentRepository,
    required TutorRepository tutorRepository,
    VoidCallback? onSignedOut,
  }) {
    return AuthProvider._(
      authRepository,
      studentRepository,
      tutorRepository,
      onSignedOut,
    );
  }

  AuthProvider._(
    this._authRepository,
    this._studentRepository,
    this._tutorRepository,
    this._onSignedOut,
  );

  final AuthRepository _authRepository;
  final StudentRepository _studentRepository;
  final TutorRepository _tutorRepository;
  VoidCallback? _onSignedOut;

  AppUser? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  AppUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _currentUser != null;
  String? get errorMessage => _errorMessage;

  set onSignedOut(VoidCallback? callback) {
    _onSignedOut = callback;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _startLoading() {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
  }

  void _finishLoading() {
    _isLoading = false;
    notifyListeners();
  }

  void _setError(Object error) {
    _errorMessage = error.toString().replaceFirst('Exception: ', '');
    if (_errorMessage!.startsWith('Bad state: ')) {
      _errorMessage = _errorMessage!.replaceFirst('Bad state: ', '');
    }
  }

  AppUser _requireUser(UserRole requiredRole) {
    final user = _currentUser;

    if (user == null) {
      throw StateError('You must be logged in to access this profile.');
    }

    if (user.role != requiredRole) {
      throw StateError('You are not authorized to access this profile.');
    }

    return user;
  }

  Future<void> initialize() async {
    _startLoading();

    try {
      _currentUser = await _authRepository.getCurrentUser();
    } catch (error) {
      _setError(error);
    } finally {
      _isInitialized = true;
      _finishLoading();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _startLoading();

    try {
      _currentUser = await _authRepository.signIn(
        email: email,
        password: password,
      );
      _isInitialized = true;
      return true;
    } catch (error) {
      _setError(error);
      return false;
    } finally {
      _finishLoading();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    _startLoading();

    try {
      _currentUser = await _authRepository.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
      _isInitialized = true;
      return true;
    } catch (error) {
      _setError(error);
      return false;
    } finally {
      _finishLoading();
    }
  }

  Future<bool> signOut() async {
    _startLoading();

    try {
      await _authRepository.signOut();
      _currentUser = null;
      _errorMessage = null;
      _isInitialized = true;
      _onSignedOut?.call();
      return true;
    } catch (error) {
      _setError(error);
      return false;
    } finally {
      _finishLoading();
    }
  }

  Future<StudentProfile?> getStudentProfile() async {
    _startLoading();

    try {
      final user = _requireUser(UserRole.student);

      return await _studentRepository.getStudentProfileByUserId(user.id);
    } catch (error) {
      _setError(error);
      return null;
    } finally {
      _finishLoading();
    }
  }

  Future<bool> saveStudentProfile(StudentProfile profile) async {
    _startLoading();

    try {
      final user = _requireUser(UserRole.student);

      if (profile.userId != user.id) {
        throw StateError('You can only update your own student profile.');
      }

      await _studentRepository.saveStudentProfile(profile);
      return true;
    } catch (error) {
      _setError(error);
      return false;
    } finally {
      _finishLoading();
    }
  }

  Future<TutorProfile?> getTutorProfile() async {
    _startLoading();

    try {
      final user = _requireUser(UserRole.tutor);

      return await _tutorRepository.getTutorById(user.id);
    } catch (error) {
      _setError(error);
      return null;
    } finally {
      _finishLoading();
    }
  }

  Future<bool> saveTutorProfile(TutorProfile profile) async {
    _startLoading();

    try {
      final user = _requireUser(UserRole.tutor);

      if (profile.userId != user.id) {
        throw StateError('You can only update your own tutor profile.');
      }

      if (profile.sessionMinutes != 30 && profile.sessionMinutes != 60) {
        throw ArgumentError('Session duration must be 30 or 60 minutes.');
      }

      await _tutorRepository.saveTutorProfile(profile);
      return true;
    } catch (error) {
      _setError(error);
      return false;
    } finally {
      _finishLoading();
    }
  }
}
