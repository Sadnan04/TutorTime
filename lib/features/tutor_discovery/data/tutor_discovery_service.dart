import '../../../core/domain/app_user.dart';
import '../../../core/domain/repositories/tutor_repository.dart';
import '../../../core/domain/user_role.dart';
import '../domain/tutor_discovery_item.dart';

class TutorDiscoveryService {
  TutorDiscoveryService({
    required this._tutorRepository,
    List<AppUser> users = const [],
    this._usersProvider,
  }) : _users = List.unmodifiable(users);

  final TutorRepository _tutorRepository;
  final List<AppUser> _users;
  final List<AppUser> Function()? _usersProvider;

  Future<List<TutorDiscoveryItem>> getTutors({
    String searchQuery = '',
    String? subject,
  }) async {
    final profiles = await _tutorRepository.getAllTutors();
    final normalizedQuery = searchQuery.trim().toLowerCase();
    final normalizedSubject = subject?.trim().toLowerCase();

    final effectiveUsers = _usersProvider?.call() ?? _users;
    final usersById = {
      for (final user in effectiveUsers)
        if (user.role == UserRole.tutor) user.id: user,
    };

    final results = <TutorDiscoveryItem>[];

    for (final profile in profiles) {
      final user = usersById[profile.userId];
      if (user == null) continue;

      final item = TutorDiscoveryItem(
        userId: user.id,
        name: user.name,
        email: user.email,
        profile: profile,
      );

      final matchesQuery =
          normalizedQuery.isEmpty ||
          item.name.toLowerCase().contains(normalizedQuery) ||
          item.subjects.any(
            (value) => value.toLowerCase().contains(normalizedQuery),
          );

      final matchesSubject =
          normalizedSubject == null ||
          normalizedSubject.isEmpty ||
          item.subjects.any(
            (value) => value.toLowerCase() == normalizedSubject,
          );

      if (matchesQuery && matchesSubject) {
        results.add(item);
      }
    }

    return List.unmodifiable(results);
  }

  Future<List<String>> getAvailableSubjects() async {
    final profiles = await _tutorRepository.getAllTutors();
    final subjects = <String>{};

    for (final profile in profiles) {
      subjects.addAll(
        profile.subjects
            .map((subject) => subject.trim())
            .where((subject) => subject.isNotEmpty),
      );
    }

    final result = subjects.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return List.unmodifiable(result);
  }
}
