import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/booking_slot.dart';
import '../../../tutor_discovery/domain/tutor.dart';

class BookingSummaryCard extends StatelessWidget {
  const BookingSummaryCard({
    super.key,
    required this.tutor,
    required this.slot,
    required this.note,
  });

  final Tutor tutor;
  final BookingSlot slot;
  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final date = MaterialLocalizations.of(context)
        .formatMediumDate(slot.startsAt.toLocal());
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(slot.startsAt.toLocal()));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tutor', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(tutor.name, style: theme.textTheme.titleMedium),
          Text(tutor.subjects.join(' • ')),
          const Divider(height: AppSpacing.lg),
          _SummaryRow(label: 'Date', value: date),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(label: 'Time', value: time),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(
            label: 'Duration',
            value: '${tutor.sessionMinutes} minutes',
          ),
          const SizedBox(height: AppSpacing.md),
          const _SummaryRow(label: 'Price', value: 'Not specified'),
          const Divider(height: AppSpacing.lg),
          Text('Session note', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(note.isEmpty ? 'No note added' : note),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
