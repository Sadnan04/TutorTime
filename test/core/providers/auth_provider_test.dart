import 'package:flutter_test/flutter_test.dart';

import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_student_repository.dart';
import 'package:tutortime/core/data/repositories/in_memory_tutor_repository.dart';
import 'package:tutortime/core/domain/student_profile.dart';
import 'package:tutortime/core/domain/tutor_profile.dart';
import 'package:tutortime/core/domain/user_role.dart';
import 'package:tutortime/core/providers/auth_provider.dart';

void main() {
  late InMemoryAuthRepository authRepository;
  late InMemoryStudentRepository studentRepository;
  late InMemoryTutorRepository tutorRepository;
  late AuthProvider authProvider;

  setUp(() {
    authRepository = InMemoryAuthRepository();
    studentRepository = InMemoryStudentRepository();
    tutorRepository = InMemoryTutorRepository();

    authProvider = AuthProvider(
      authRepository: authRepository,
      studentRepository: studentRepository,
      tutorRepository: tutorRepository,
    );
  });

  tearDown(() {
    authProvider.dispose();
  });

  group('AuthProvider', () {
    test('starts without an authenticated user', () {
      expect(authProvider.currentUser, isNull);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.errorMessage, isNull);
    });

    test('registers a student successfully', () async {
      final result = await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      expect(result, isTrue);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.currentUser?.role, UserRole.student);
      expect(authProvider.errorMessage, isNull);
    });

    test('registers a tutor successfully', () async {
      final result = await authProvider.register(
        name: 'Tutor One',
        email: 'tutor@example.com',
        password: 'password123',
        role: 'tutor',
      );

      expect(result, isTrue);
      expect(authProvider.currentUser?.role, UserRole.tutor);
    });

    test('reports an error for invalid login', () async {
      final result = await authProvider.signIn(
        email: 'unknown@example.com',
        password: 'wrongpassword',
      );

      expect(result, isFalse);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('signs out and clears the current user', () async {
      await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      final result = await authProvider.signOut();

      expect(result, isTrue);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.isAuthenticated, isFalse);
    });

    test('rejects duplicate email registration', () async {
      await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      final result = await authProvider.register(
        name: 'Student Two',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      expect(result, isFalse);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('allows a student to save and read their own profile', () async {
      await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      final userId = authProvider.currentUser!.id;

      final saved = await authProvider.saveStudentProfile(
        StudentProfile(
          userId: userId,
          educationLevel: 'University',
          learningGoals: ['Mathematics'],
        ),
      );

      final profile = await authProvider.getStudentProfile();

      expect(saved, isTrue);
      expect(profile?.userId, userId);
      expect(profile?.educationLevel, 'University');
    });

    test('prevents a student from saving another user profile', () async {
      await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );

      final saved = await authProvider.saveStudentProfile(
        const StudentProfile(
          userId: 'another-user',
          educationLevel: 'University',
          learningGoals: ['Mathematics'],
        ),
      );

      expect(saved, isFalse);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('prevents a tutor from accessing student profile', () async {
      await authProvider.register(
        name: 'Tutor One',
        email: 'tutor@example.com',
        password: 'password123',
        role: 'tutor',
      );

      final profile = await authProvider.getStudentProfile();

      expect(profile, isNull);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('allows a tutor to save and read their own profile', () async {
      await authProvider.register(
        name: 'Tutor One',
        email: 'tutor@example.com',
        password: 'password123',
        role: 'tutor',
      );

      final userId = authProvider.currentUser!.id;

      final saved = await authProvider.saveTutorProfile(
        TutorProfile(
          userId: userId,
          subjects: ['Physics'],
          biography: 'Experienced physics tutor.',
          sessionMinutes: 60,
          hourlyRate: 25,
          currency: 'USD',
        ),
      );

      final profile = await authProvider.getTutorProfile();

      expect(saved, isTrue);
      expect(profile?.userId, userId);
      expect(profile?.subjects, contains('Physics'));
    });

    test('prevents a tutor from updating another user profile', () async {
      await authProvider.register(
        name: 'Tutor One',
        email: 'tutor@example.com',
        password: 'password123',
        role: 'tutor',
      );

      final saved = await authProvider.saveTutorProfile(
        const TutorProfile(
          userId: 'another-user',
          subjects: ['Physics'],
          biography: 'Experienced tutor.',
          sessionMinutes: 60,
          hourlyRate: 25,
          currency: 'USD',
        ),
      );

      expect(saved, isFalse);
      expect(authProvider.errorMessage, isNotNull);
    });

    test('clears an error when clearError is called', () async {
      await authProvider.signIn(
        email: 'unknown@example.com',
        password: 'wrongpassword',
      );

      expect(authProvider.errorMessage, isNotNull);

      authProvider.clearError();

      expect(authProvider.errorMessage, isNull);
    });

    test('initialize restores signed-in user and sets isInitialized', () async {
      await authRepository.register(
        name: 'Restored Student',
        email: 'restored@example.com',
        password: 'password123',
        role: 'student',
      );

      final restoredProvider = AuthProvider(
        authRepository: authRepository,
        studentRepository: studentRepository,
        tutorRepository: tutorRepository,
      );
      expect(restoredProvider.isInitialized, isFalse);

      await restoredProvider.initialize();

      expect(restoredProvider.isInitialized, isTrue);
      expect(restoredProvider.isAuthenticated, isTrue);
      expect(restoredProvider.currentUser?.email, 'restored@example.com');
      restoredProvider.dispose();
    });

    test('signOut clears error and invokes onSignedOut callback', () async {
      var callbackCount = 0;
      authProvider.onSignedOut = () => callbackCount++;

      await authProvider.register(
        name: 'Student One',
        email: 'student@example.com',
        password: 'password123',
        role: 'student',
      );
      await authProvider.saveTutorProfile(
        const TutorProfile(
          userId: 'other',
          subjects: ['Math'],
          biography: 'Bio',
          sessionMinutes: 60,
          hourlyRate: 500,
          currency: 'BDT',
        ),
      );
      expect(authProvider.errorMessage, isNotNull);

      final signedOut = await authProvider.signOut();

      expect(signedOut, isTrue);
      expect(callbackCount, 1);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.errorMessage, isNull);
    });

    test(
      'rejects tutor session duration other than 30 or 60 minutes',
      () async {
        await authProvider.register(
          name: 'Tutor One',
          email: 'tutor@example.com',
          password: 'password123',
          role: 'tutor',
        );

        final userId = authProvider.currentUser!.id;
        final saved = await authProvider.saveTutorProfile(
          TutorProfile(
            userId: userId,
            subjects: const ['Physics'],
            biography: 'Experienced tutor.',
            sessionMinutes: 45,
            hourlyRate: 500,
            currency: 'BDT',
          ),
        );

        expect(saved, isFalse);
        expect(authProvider.errorMessage, contains('30 or 60'));
      },
    );

    test('rejects tutor session duration other than 30 or 60 minutes', () async {
      await authProvider.register(
        name: 'Tutor One',
        email: 'tutor@example.com',
        password: 'password123',
        role: 'tutor',
      );

      final userId = authProvider.currentUser!.id;
      final saved = await authProvider.saveTutorProfile(
        TutorProfile(
          userId: userId,
          subjects: const ['Physics'],
          biography: 'Experienced tutor.',
          sessionMinutes: 45,
          hourlyRate: 500,
          currency: 'BDT',
        ),
      );

      expect(saved, isFalse);
      expect(authProvider.errorMessage, contains('30 or 60'));
    });
  });
}
