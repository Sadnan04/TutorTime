import 'package:flutter/material.dart';

import '../widgets/dashboard_placeholder.dart';
import '../widgets/dashboard_shell.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Student Dashboard',
      destinations: const [
        DashboardDestination(
          label: 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          page: DashboardPlaceholder(
            title: 'Welcome, Student!',
            description:
                'Your learning journey starts here. '
                'Explore tutors and manage your learning sessions.',
            icon: Icons.school_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Find Tutors',
          icon: Icons.search_rounded,
          selectedIcon: Icons.person_search_rounded,
          page: DashboardPlaceholder(
            title: 'Find Tutors',
            description:
                'Discover tutors and explore the subjects '
                'you want to learn.',
            icon: Icons.person_search_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Bookings',
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month_rounded,
          page: DashboardPlaceholder(
            title: 'My Bookings',
            description:
                'View your upcoming and past tutoring '
                'sessions.',
            icon: Icons.event_note_rounded,
          ),
        ),
        DashboardDestination(
          label: 'Profile',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          page: DashboardPlaceholder(
            title: 'Student Profile',
            description:
                'Manage your personal information and '
                'learning preferences.',
            icon: Icons.account_circle_rounded,
          ),
        ),
      ],
    );
  }
}
