import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/navigation/presentation/screens/role_selection_screen.dart';

void main() {
  runApp(const TutorTimeApp());
}

class TutorTimeApp extends StatelessWidget {
  const TutorTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TutorTime',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const RoleSelectionScreen(),
    );
  }
}
