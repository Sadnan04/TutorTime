import 'package:flutter/material.dart';

import '../../../../core/domain/user_role.dart';
import '../../../../core/providers/auth_scope.dart';
import '../screens/role_selection_screen.dart';
import '../screens/student_dashboard_screen.dart';
import '../screens/tutor_dashboard_screen.dart';

/// Returns the dashboard root widget for [role].
Widget dashboardForRole(UserRole role) {
  return switch (role) {
    UserRole.student => const StudentDashboardScreen(),
    UserRole.tutor => const TutorDashboardScreen(),
  };
}

/// Clears the navigation stack and navigates to the dashboard for [role].
void navigateToRoleDashboard(BuildContext context, UserRole role) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => dashboardForRole(role)),
    (route) => false,
  );
}

/// Root navigation gate that restores session state and directs authenticated
/// users to their role-specific dashboard or unauthenticated users to login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);

    if (auth.isLoading && !auth.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = auth.currentUser;
    if (user == null) {
      return const RoleSelectionScreen();
    }

    return dashboardForRole(user.role);
  }
}

/// Route guard preventing unauthenticated or mismatched-role access to a
/// role-specific dashboard screen.
class RoleGuard extends StatelessWidget {
  const RoleGuard({super.key, required this.requiredRole, required this.child});

  final UserRole requiredRole;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final user = auth?.currentUser;

    if (user == null) {
      return const RoleSelectionScreen();
    }

    if (user.role != requiredRole) {
      return dashboardForRole(user.role);
    }

    return child;
  }
}
