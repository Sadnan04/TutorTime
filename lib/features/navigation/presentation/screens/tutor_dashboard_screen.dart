import 'package:flutter/material.dart';

import '../../../../core/domain/user_role.dart';
import '../../../availability/presentation/screens/availability_screen.dart';
import '../../../booking_management/presentation/screens/tutor_schedule_screen.dart';
import '../../../profile/presentation/screens/tutor_profile_screen.dart';
import '../widgets/dashboard_shell.dart';
import '../widgets/role_navigation.dart';
import '../widgets/tutor_home_view.dart';

class TutorDashboardScreen extends StatelessWidget {
  const TutorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      requiredRole: UserRole.tutor,
      child: DashboardShell(
        title: 'Tutor Dashboard',
        destinations: const [
          DashboardDestination(
            label: 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            page: TutorHomeView(),
          ),
          DashboardDestination(
            label: 'Schedule',
            icon: Icons.calendar_today_outlined,
            selectedIcon: Icons.calendar_today_rounded,
            page: TutorScheduleScreen(),
          ),
          DashboardDestination(
            label: 'Availability',
            icon: Icons.schedule_outlined,
            selectedIcon: Icons.schedule_rounded,
            page: AvailabilityScreen(),
          ),
          DashboardDestination(
            label: 'Profile',
            icon: Icons.person_outline_rounded,
            selectedIcon: Icons.person_rounded,
            page: TutorProfileScreen(),
          ),
        ],
      ),
    );
  }
}
