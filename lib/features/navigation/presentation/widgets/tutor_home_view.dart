import 'package:flutter/material.dart';

import '../../../../core/domain/booking_status.dart';
import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_section_header.dart';
import 'dashboard_shell.dart';

class TutorHomeView extends StatelessWidget {
  const TutorHomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = AuthScope.maybeOf(context)?.currentUser;
    final rawName = user?.name.trim() ?? '';
    final displayName = rawName.isEmpty ? 'Tutor' : rawName;

    final bookingProvider = BookingScope.maybeOf(context);
    final tutorBookings = bookingProvider?.tutorBookings ?? const [];
    final upcoming =
        tutorBookings
            .where((booking) => booking.status == BookingStatus.upcoming)
            .toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final completedCount = tutorBookings
        .where((booking) => booking.status == BookingStatus.completed)
        .length;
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
                      '${upcoming.length} upcoming session(s) • $completedCount completed.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(
                title: 'Next session',
                subtitle: 'Your earliest upcoming teaching session.',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: nextBooking == null
                    ? Text(
                        'No upcoming sessions in your current schedule window.',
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
                            'Student: ${bookingProvider?.studentDisplayName(nextBooking.studentId) ?? 'Unknown user'}',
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
                subtitle: 'Manage your teaching schedule and availability.',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Open Schedule',
                icon: Icons.calendar_today_rounded,
                isExpanded: true,
                onPressed: () => DashboardShell.selectTabOf(context, 1),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Manage Availability',
                icon: Icons.schedule_rounded,
                variant: AppButtonVariant.secondary,
                isExpanded: true,
                onPressed: () => DashboardShell.selectTabOf(context, 2),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Teaching Profile',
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
