import 'package:flutter/material.dart';

import '../../../../core/domain/booking.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import 'booking_status_chip.dart';

class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
    this.personLabel = 'Tutor',
  });

  final Booking booking;
  final VoidCallback? onTap;
  final String personLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localStart = booking.startAt.toLocal();
    final localEnd = booking.endAt.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(localStart);
    final startTime = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(localStart));
    final endTime = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(localEnd));

    final tutorName = booking.tutorNameSnapshot.trim().isEmpty
        ? 'Unknown user'
        : booking.tutorNameSnapshot.trim();

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  booking.subject,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              BookingStatusChip(status: booking.status),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('$personLabel: $tutorName', style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text(date)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text('$startTime - $endTime')),
              Text(
                '${booking.sessionMinutes} min',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
