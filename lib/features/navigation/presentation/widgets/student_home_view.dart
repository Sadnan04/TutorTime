import 'package:flutter/material.dart';

import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import 'dashboard_shell.dart';

class StudentHomeView extends StatelessWidget {
  const StudentHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = AuthScope.maybeOf(context)?.currentUser;
    final rawName = user?.name.trim() ?? '';
    final displayName = rawName.isEmpty ? 'Student' : rawName;

    final bookingProvider = BookingScope.maybeOf(context);
    final upcoming = bookingProvider?.upcomingStudentBookings ?? const [];
    final nextBooking = upcoming.isNotEmpty ? upcoming.first : null;
    final localizations = MaterialLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, $displayName!',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'You have ${upcoming.length} of 3 upcoming sessions booked.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Next session',
                subtitle: 'Your earliest upcoming tutoring appointment.',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: nextBooking == null
                    ? Text(
                        'No upcoming sessions yet. Browse tutors to book your next session.',
                        style: theme.textTheme.bodyMedium,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nextBooking.subject,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Tutor: ${nextBooking.tutorNameSnapshot}',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${localizations.formatMediumDate(nextBooking.startAt.toLocal())} • '
                            '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(nextBooking.startAt.toLocal()))}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Quick actions',
                subtitle: 'Jump directly to key student workflows.',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Browse Tutors',
                icon: Icons.person_search_rounded,
                isExpanded: true,
                onPressed: () => DashboardShell.selectTabOf(context, 1),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'View Bookings',
                icon: Icons.calendar_month_rounded,
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: () => DashboardShell.selectTabOf(context, 2),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'View Profile',
                icon: Icons.person_rounded,
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: () => DashboardShell.selectTabOf(context, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
