import 'package:flutter/material.dart';

import '../../../../core/domain/booking_status.dart';

class BookingStatusChip extends StatelessWidget {
  const BookingStatusChip({
    super.key,
    required this.status,
  });

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, color) = switch (status) {
      BookingStatus.upcoming => ('Upcoming', theme.colorScheme.primary),
      BookingStatus.cancelled => ('Cancelled', theme.colorScheme.error),
      BookingStatus.completed => ('Completed', Colors.green.shade700),
      BookingStatus.noShow => ('No-show', Colors.orange.shade800),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
