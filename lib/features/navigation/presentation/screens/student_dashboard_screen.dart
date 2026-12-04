import 'package:flutter/material.dart';

import '../../../../core/domain/user_role.dart';
import '../../../booking_management/presentation/screens/my_bookings_screen.dart';
import '../../../profile/presentation/screens/student_profile_screen.dart';
import '../../../tutor_discovery/presentation/screens/tutor_discovery_screen.dart';
import '../widgets/dashboard_shell.dart';
import '../widgets/role_navigation.dart';
import '../widgets/student_home_view.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      requiredRole: UserRole.student,
      child: DashboardShell(
        title: 'Student Dashboard',
        destinations: const [
          DashboardDestination(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            page: StudentHomeView(),
          ),
          DashboardDestination(
            label: 'Find Tutors',
            icon: Icons.search_rounded,
            selectedIcon: Icons.person_search_rounded,
            page: TutorDiscoveryScreen(),
          ),
          DashboardDestination(
            label: 'Bookings',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            page: MyBookingsScreen(),
          ),
          DashboardDestination(
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            page: StudentProfileScreen(),
          ),
        ],
      ),
    );
  }
}
