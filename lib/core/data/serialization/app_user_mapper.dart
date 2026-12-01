import '../../domain/app_user.dart';
import '../../domain/user_role.dart';

class AppUserMapper {
  const AppUserMapper._();

  static Map<String, dynamic> toMap(AppUser user) {
    return {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'role': switch (user.role) {
        UserRole.student => 'student',
        UserRole.tutor => 'tutor',
      },
    };
  }

  static AppUser fromMap(Map<String, dynamic> map) {
    final roleValue = map['role'];

    final role = switch (roleValue) {
      'student' => UserRole.student,
      'tutor' => UserRole.tutor,
      _ => throw FormatException('Unknown user role: $roleValue'),
    };

    return AppUser(
      id: map['id'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      role: role,
    );
  }
}
