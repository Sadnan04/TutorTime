import 'package:flutter/material.dart';

import '../../../../core/data/repositories/in_memory_booking_repository.dart';
import '../../../../core/data/seed_data.dart';
import '../../../../core/domain/user_role.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../availability/presentation/screens/availability_screen.dart';
import '../../../booking_management/presentation/screens/tutor_schedule_screen.dart';
import '../../../profile/presentation/screens/tutor_profile_screen.dart';
import '../widgets/dashboard_placeholder.dart';
import '../widgets/dashboard_shell.dart';
import '../widgets/role_navigation.dart';

class TutorDashboardScreen extends StatelessWidget {
  const TutorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final tutorId = auth?.currentUser?.id ?? 'tutor-001';
    final repository = InMemoryBookingRepository(
      initialBookings: SeedData.bookings,
      initialEvents: SeedData.bookingEvents,
    );

    return RoleGuard(
      requiredRole: UserRole.tutor,
      child: DashboardShell(
        title: 'Tutor Dashboard',
        destinations: [
          const DashboardDestination(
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
            page: TutorScheduleScreen(repository: repository, tutorId: tutorId),
          ),
          const DashboardDestination(
            label: 'Availability',
            icon: Icons.schedule_outlined,
            selectedIcon: Icons.schedule_rounded,
            page: AvailabilityScreen(),
          ),
          const DashboardDestination(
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
