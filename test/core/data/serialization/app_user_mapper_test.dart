import 'package:flutter_test/flutter_test.dart';
import 'package:tutortime/core/data/serialization/app_user_mapper.dart';
import 'package:tutortime/core/domain/app_user.dart';
import 'package:tutortime/core/domain/user_role.dart';

void main() {
  group('AppUserMapper', () {
    test('serializes student role as a stable string', () {
      const user = AppUser(
        id: 'student-1',
        name: 'Student One',
        email: 'student@example.com',
        role: UserRole.student,
      );

      final map = AppUserMapper.toMap(user);

      expect(map['role'], 'student');
      expect(map['id'], 'student-1');
    });

    test('serializes tutor role as a stable string', () {
      const user = AppUser(
        id: 'tutor-1',
        name: 'Tutor One',
        email: 'tutor@example.com',
        role: UserRole.tutor,
      );

      final map = AppUserMapper.toMap(user);

      expect(map['role'], 'tutor');
    });

    test('restores an AppUser from a map', () {
      final user = AppUserMapper.fromMap({
        'id': 'student-1',
        'name': 'Student One',
        'email': 'student@example.com',
        'role': 'student',
      });

      expect(user.id, 'student-1');
      expect(user.name, 'Student One');
      expect(user.email, 'student@example.com');
      expect(user.role, UserRole.student);
    });

    test('throws FormatException for an unknown role', () {
      expect(
        () => AppUserMapper.fromMap({
          'id': 'user-1',
          'name': 'Unknown User',
          'email': 'unknown@example.com',
          'role': 'admin',
        }),
        throwsFormatException,
      );
    });
  });
}
