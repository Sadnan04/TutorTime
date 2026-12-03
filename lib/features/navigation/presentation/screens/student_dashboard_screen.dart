import 'package:flutter/material.dart';

import '../../../../core/data/repositories/in_memory_booking_repository.dart';
import '../../../../core/data/seed_data.dart';
import '../../../../core/domain/user_role.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../booking_management/presentation/screens/my_bookings_screen.dart';
import '../../../profile/presentation/screens/student_profile_screen.dart';
import '../../../tutor_discovery/presentation/screens/tutor_discovery_screen.dart';
import '../widgets/dashboard_placeholder.dart';
import '../widgets/dashboard_shell.dart';
import '../widgets/role_navigation.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final studentId = auth?.currentUser?.id ?? 'student-001';
    final repository = InMemoryBookingRepository(
      initialBookings: SeedData.bookings,
      initialEvents: SeedData.bookingEvents,
    );

    return RoleGuard(
      requiredRole: UserRole.student,
      child: DashboardShell(
        title: 'Student Dashboard',
        destinations: [
          const DashboardDestination(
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
          const DashboardDestination(
            label: 'Find Tutors',
            icon: Icons.search_rounded,
            selectedIcon: Icons.person_search_rounded,
            page: TutorDiscoveryScreen(),
          ),
          DashboardDestination(
            label: 'Bookings',
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month_rounded,
            page: MyBookingsScreen(
              repository: repository,
              studentId: studentId,
            ),
          ),
          const DashboardDestination(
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
