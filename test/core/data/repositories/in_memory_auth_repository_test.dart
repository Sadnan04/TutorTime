import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/repositories/in_memory_auth_repository.dart';
import 'package:tutortime/core/domain/user_role.dart';

void main() {
  group('InMemoryAuthRepository', () {
    late InMemoryAuthRepository repository;

    setUp(() {
      repository = InMemoryAuthRepository();
    });

    test('starts without a signed-in user', () async {
      final user = await repository.getCurrentUser();

      expect(user, isNull);
    });

    test('registers a student and signs them in', () async {
      final user = await repository.register(
        name: 'Ayesha Rahman',
        email: 'ayesha@example.com',
        password: 'test123',
        role: 'student',
      );

      expect(user.name, 'Ayesha Rahman');
      expect(user.email, 'ayesha@example.com');
      expect(user.role, UserRole.student);
      expect(await repository.getCurrentUser(), user);
    });

    test('normalizes name, email and role', () async {
      final user = await repository.register(
        name: '  Ayesha Rahman  ',
        email: '  AYESHA@EXAMPLE.COM ',
        password: 'test123',
        role: ' STUDENT ',
      );

      expect(user.name, 'Ayesha Rahman');
      expect(user.email, 'ayesha@example.com');
      expect(user.role, UserRole.student);
    });

    test('registers a tutor', () async {
      final user = await repository.register(
        name: 'Nusrat Jahan',
        email: 'nusrat@example.com',
        password: 'test123',
        role: 'tutor',
      );

      expect(user.role, UserRole.tutor);
    });

    test('rejects an empty name', () async {
      expect(
        () => repository.register(
          name: ' ',
          email: 'test@example.com',
          password: 'test123',
          role: 'student',
        ),
        throwsArgumentError,
      );
    });

    test('rejects an invalid email', () async {
      expect(
        () => repository.register(
          name: 'Ayesha',
          email: 'invalid-email',
          password: 'test123',
          role: 'student',
        ),
        throwsArgumentError,
      );
    });

    test('rejects a short password', () async {
      expect(
        () => repository.register(
          name: 'Ayesha',
          email: 'test@example.com',
          password: '123',
          role: 'student',
        ),
        throwsArgumentError,
      );
    });

    test('rejects an unsupported role', () async {
      expect(
        () => repository.register(
          name: 'Ayesha',
          email: 'test@example.com',
          password: 'test123',
          role: 'admin',
        ),
        throwsArgumentError,
      );
    });

    test('rejects duplicate email addresses', () async {
      await repository.register(
        name: 'Ayesha',
        email: 'test@example.com',
        password: 'test123',
        role: 'student',
      );

      expect(
        () => repository.register(
          name: 'Another User',
          email: 'TEST@example.com',
          password: 'test456',
          role: 'tutor',
        ),
        throwsStateError,
      );
    });

    test('signs in using normalized email', () async {
      await repository.register(
        name: 'Ayesha',
        email: 'ayesha@example.com',
        password: 'test123',
        role: 'student',
      );

      await repository.signOut();

      final user = await repository.signIn(
        email: ' AYESHA@EXAMPLE.COM ',
        password: 'test123',
      );

      expect(user.email, 'ayesha@example.com');
      expect(await repository.getCurrentUser(), user);
    });

    test('rejects incorrect credentials', () async {
      await repository.register(
        name: 'Ayesha',
        email: 'ayesha@example.com',
        password: 'test123',
        role: 'student',
      );

      await repository.signOut();

      expect(
        () => repository.signIn(
          email: 'ayesha@example.com',
          password: 'wrong123',
        ),
        throwsStateError,
      );
    });

    test('signs out the current user', () async {
      await repository.register(
        name: 'Ayesha',
        email: 'ayesha@example.com',
        password: 'test123',
        role: 'student',
      );

      await repository.signOut();

      expect(await repository.getCurrentUser(), isNull);
    });
  });
}
