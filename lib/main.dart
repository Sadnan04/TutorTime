import 'package:flutter/material.dart';

import 'core/data/repositories/in_memory_auth_repository.dart';
import 'core/data/repositories/in_memory_student_repository.dart';
import 'core/data/repositories/in_memory_tutor_repository.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/auth_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/presentation/screens/role_selection_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider = AuthProvider(
    authRepository: InMemoryAuthRepository(),
    studentRepository: InMemoryStudentRepository(),
    tutorRepository: InMemoryTutorRepository(),
  );

  runApp(TutorTimeApp(authProvider: authProvider));
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({super.key, required this.authProvider});

  final AuthProvider authProvider;

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      notifier: authProvider,
      child: MaterialApp(
        title: 'TutorTime',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const RoleSelectionScreen(),
      ),
    );
  }
}
