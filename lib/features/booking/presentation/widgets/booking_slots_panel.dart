import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_loading_indicator.dart';
import '../../domain/booking_slot.dart';

class BookingSlotsPanel extends StatelessWidget {
  const BookingSlotsPanel({
    super.key,
    required this.slots,
    required this.selectedSlotId,
    required this.onSlotSelected,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  final List<BookingSlot> slots;
  final String? selectedSlotId;
  final ValueChanged<BookingSlot> onSlotSelected;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: AppLoadingIndicator(
            label: 'Loading sample times',
            message: 'Please wait while sample times are prepared.',
          ),
        ),
      );
    }

    if (errorMessage != null) {
      return AppErrorState(
        title: 'Unable to load sample times',
        message: errorMessage!,
        onRetry: onRetry,
      );
    }

    if (slots.isEmpty) {
      return const AppEmptyState(
        title: 'No sample times',
        message:
            'There are no demonstration slots for this date. Try another date.',
        icon: Icons.event_busy_outlined,
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: slots.map((slot) {
        final time = MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay.fromDateTime(slot.startsAt.toLocal()));

        return ChoiceChip(
          label: Text(time),
          selected: selectedSlotId == slot.id,
          onSelected: (_) => onSlotSelected(slot),
        );
      }).toList(),
    );
  }
}
