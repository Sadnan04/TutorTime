import 'package:flutter/material.dart';

import '../widgets/dashboard_placeholder.dart';
import '../widgets/dashboard_shell.dart';

class TutorDashboardScreen extends StatelessWidget {
  const TutorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Tutor Dashboard',
      destinations: const [
        DashboardDestination(
          label: 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          page: DashboardPlaceholder(
            title: 'Welcome, Tutor!',
            description:
                'Manage your teaching activity and '
                'upcoming tutoring sessions.',
            icon: Icons.school_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Schedule',
          icon: Icons.calendar_today_outlined,
          selectedIcon: Icons.calendar_today_rounded,
          page: DashboardPlaceholder(
            title: 'Tutor Schedule',
            description:
                'Review your daily and weekly tutoring '
                'sessions.',
            icon: Icons.event_note_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Availability',
          icon: Icons.schedule_outlined,
          selectedIcon: Icons.schedule_rounded,
          page: DashboardPlaceholder(
            title: 'Manage Availability',
            description:
                'Set your weekly teaching hours and '
                'manage time off.',
            icon: Icons.access_time_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Profile',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          page: DashboardPlaceholder(
            title: 'Tutor Profile',
            description:
                'Manage your tutor information and '
                'teaching profile.',
            icon: Icons.account_circle_rounded,
          ),
        ),
      ],
    );
  }
}
